## Client-side file saving utility utilizing HTML5 Blob and Anchor download triggers or native filesystem I/O.

import ../../containers/dialogs/file_dialog_types

type
  FileSaver* = ref object

proc newFileSaver*(): FileSaver =
  FileSaver()

when defined(js):
  import std/dom

  proc downloadBlob(name: cstring, mime: cstring, data: seq[byte], isText: bool, text: cstring,
                    callback: proc(success: bool) {.closure.}) =
    {.emit: """
      var blob = `isText` ? new Blob([`text`], {type: `mime`}) : new Blob([new Uint8Array(`data`)], {type: `mime`});
      var link = document.createElement('a');
      link.href = URL.createObjectURL(blob);
      link.download = `name`;
      link.style.display = 'none';
      document.body.appendChild(link);
      link.click();
      setTimeout(function() {
        document.body.removeChild(link);
        URL.revokeObjectURL(link.href);
        if (`callback`) `callback`(true);
      }, 100);
    """.}

  proc saveText*(self: FileSaver, fileName: string, text: string, callback: proc(success: bool) {.closure.}) =
    let name = if fileName.len > 0: fileName else: "download.txt"
    downloadBlob(cstring(name), "text/plain;charset=utf-8", @[], true, cstring(text), callback)

  proc saveBinary*(self: FileSaver, fileName: string, bytes: openArray[byte], callback: proc(success: bool) {.closure.}) =
    let name = if fileName.len > 0: fileName else: "download.bin"
    downloadBlob(cstring(name), "application/octet-stream", @bytes, false, "", callback)

else:
  import std/os

  proc saveText*(self: FileSaver, fileName: string, text: string, callback: proc(success: bool) {.closure.}) =
    if fileName.len == 0:
      if not callback.isNil: callback(false)
      return
    try:
      writeFile(fileName, text)
      if not callback.isNil: callback(true)
    except IOError:
      if not callback.isNil: callback(false)

  proc saveBinary*(self: FileSaver, fileName: string, bytes: openArray[byte], callback: proc(success: bool) {.closure.}) =
    if fileName.len == 0:
      if not callback.isNil: callback(false)
      return
    try:
      let f = open(fileName, fmWrite)
      if bytes.len > 0:
        discard f.writeBuffer(unsafeAddr bytes[0], bytes.len)
      f.close()
      if not callback.isNil: callback(true)
    except IOError:
      if not callback.isNil: callback(false)
