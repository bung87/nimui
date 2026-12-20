## Bridge between the file dialog classes and the platform (SDL3 native dialogs, installed by app_impl).
## SDL invokes the result callback possibly on another thread, so results are queued under a lock and
## delivered to their closures on the main thread by pumpFileDialogResults() (called every frame).

import std/[tables, strutils]
when not defined(js):
  import std/locks

type
  FileDialogKind* = enum fdOpenFile, fdSaveFile, fdOpenFolder
  FileDialogFilter* = tuple[name, pattern: string]   ## pattern like "png;jpg" (SDL format)
  FileDialogResultProc* = proc(paths: seq[string], cancelled: bool) {.closure.}

when defined(js):
  var
    fileDialogHook*: proc(kind: FileDialogKind, id: int, title: string, filters: seq[FileDialogFilter],
                          defaultLocation: string, multiple: bool) {.closure.} = nil
    waiting: Table[int, FileDialogResultProc]
    nextId = 1
    queued: seq[(int, string, bool)]

  proc extensionsToPattern*(extensions: string): string =
    var parts: seq[string]
    for e in extensions.split({',', ';', ' '}):
      let t = e.strip().replace("*", "").replace(".", "")
      if t.len > 0: parts.add t
    parts.join(";")

  proc requestFileDialog*(kind: FileDialogKind, title: string, filters: seq[FileDialogFilter],
                          defaultLocation: string, multiple: bool, onResult: FileDialogResultProc) =
    if fileDialogHook.isNil:
      onResult(@[], true)
      return
    let id = nextId
    inc nextId
    waiting[id] = onResult
    fileDialogHook(kind, id, title, filters, defaultLocation, multiple)

  proc deliverFileDialogResult*(id: int, joinedPaths: cstring, cancelled: bool) =
    queued.add (id, $joinedPaths, cancelled)

  proc deliverFileDialogResult*(id: int, paths: seq[string], cancelled: bool) =
    queued.add (id, paths.join("\n"), cancelled)

  proc pumpFileDialogResults*() =
    let q = queued
    queued = @[]
    for (id, data, cancelled) in q:
      if waiting.hasKey(id):
        let cb = waiting[id]
        waiting.del(id)
        let paths = if data.len == 0: @[] else: data.split('\n')
        cb(paths, cancelled or paths.len == 0)
else:
  const MaxPending = 16

  var
    fileDialogHook*: proc(kind: FileDialogKind, id: int, title: string, filters: seq[FileDialogFilter],
                          defaultLocation: string, multiple: bool) {.closure.} = nil
    waiting: Table[int, FileDialogResultProc]
    nextId = 1
    lock: Lock
    qIds: array[MaxPending, int]
    qData: array[MaxPending, cstring]    # '\n' separated paths (C heap: safe to hand over between threads)
    qCancelled: array[MaxPending, bool]
    qCount = 0

  initLock(lock)

  proc c_strdup(s: cstring): cstring {.importc: "strdup", header: "<string.h>".}
  proc c_free(p: pointer) {.importc: "free", header: "<stdlib.h>".}

  proc extensionsToPattern*(extensions: string): string =
    ## Haxe extension lists ("png, gif, jpg") -> SDL patterns ("png;gif;jpg")
    var parts: seq[string]
    for e in extensions.split({',', ';', ' '}):
      let t = e.strip().replace("*", "").replace(".", "")
      if t.len > 0: parts.add t
    parts.join(";")

  proc requestFileDialog*(kind: FileDialogKind, title: string, filters: seq[FileDialogFilter],
                          defaultLocation: string, multiple: bool, onResult: FileDialogResultProc) =
    if fileDialogHook.isNil:
      onResult(@[], true)      # no native dialog available -> behaves as cancelled
      return
    let id = nextId
    inc nextId
    if waiting.len == 0 and id > 1_000_000: nextId = 1
    waiting[id] = onResult
    fileDialogHook(kind, id, title, filters, defaultLocation, multiple)

  proc deliverFileDialogResult*(id: int, joinedPaths: cstring, cancelled: bool) =
    ## thread-safe: may be called from SDL's dialog thread
    withLock lock:
      if qCount < MaxPending:
        qIds[qCount] = id
        qData[qCount] = if joinedPaths.isNil: nil else: c_strdup(joinedPaths)
        qCancelled[qCount] = cancelled
        inc qCount

  proc deliverFileDialogResult*(id: int, paths: seq[string], cancelled: bool) =
    deliverFileDialogResult(id, cstring(paths.join("\n")), cancelled)

  proc pumpFileDialogResults*() =
    ## main thread: run the closures of finished dialogs
    var ids: seq[int]
    var data: seq[string]
    var cancelled: seq[bool]
    withLock lock:
      for i in 0 ..< qCount:
        ids.add qIds[i]
        data.add(if qData[i].isNil: "" else: $qData[i])
        cancelled.add qCancelled[i]
        if not qData[i].isNil: c_free(qData[i])
        qData[i] = nil
      qCount = 0
    for i in 0 ..< ids.len:
      if waiting.hasKey(ids[i]):
        let cb = waiting[ids[i]]
        waiting.del(ids[i])
        let paths = if data[i].len == 0: @[] else: data[i].split('\n')
        cb(paths, cancelled[i] or paths.len == 0)
