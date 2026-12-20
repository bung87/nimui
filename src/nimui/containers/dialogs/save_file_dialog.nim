## Save file dialog writing content to a targeted disk path or triggering a browser download.

import ./dialog_button
import ./file_dialog_types
import std/os except FileInfo
import std/strutils
import ../../backend/file_dialog_hooks
when defined(js):
  import ../../util/html5/file_saver

type
  SaveFileDialogOptions* = object
    writeAsBinary*: bool
    extensions*: seq[FileDialogExtensionInfo]
    title*: string

# --- forward declarations (auto) ---
proc initSaveFileDialogOptions*(): SaveFileDialogOptions
proc initSaveFileDialogOptions*(): SaveFileDialogOptions =
  SaveFileDialogOptions(
    writeAsBinary: false,
    extensions: @[],
    title: "Save File"
  )

type
  SaveFileDialog* = ref object of RootObj
    options*: SaveFileDialogOptions
    fileInfo*: FileInfo
    callback*: proc(btn: DialogButton, success: bool, path: string) {.closure.}

proc newSaveFileDialog*(options: SaveFileDialogOptions = initSaveFileDialogOptions()): SaveFileDialog =
  SaveFileDialog(
    options: options,
    fileInfo: FileInfo(),
    callback: nil
  )

proc show*(self: SaveFileDialog) =
  when defined(js):
    let saver = newFileSaver()
    if self.options.writeAsBinary or self.fileInfo.isBinary:
      saver.saveBinary(self.fileInfo.name, self.fileInfo.bytes, proc(success: bool) =
        if not self.callback.isNil:
          self.callback(if success: DialogButtonOk else: DialogButtonCancel, success, self.fileInfo.name)
      )
    else:
      saver.saveText(self.fileInfo.name, self.fileInfo.text, proc(success: bool) =
        if not self.callback.isNil:
          self.callback(if success: DialogButtonOk else: DialogButtonCancel, success, self.fileInfo.name)
      )
  else:
    var filters: seq[FileDialogFilter]
    for e in self.options.extensions:
      filters.add (name: e.label, pattern: extensionsToPattern(e.extension))
    let selfRef = self
    requestFileDialog(fdSaveFile, self.options.title, filters, self.fileInfo.name, false,
      proc(paths: seq[string], cancelled: bool) =
        if cancelled:
          if not selfRef.callback.isNil: selfRef.callback(DialogButtonCancel, false, "")
          return
        let path = paths[0]
        var ok = true
        try:
          if selfRef.options.writeAsBinary or selfRef.fileInfo.isBinary:
            var content = newString(selfRef.fileInfo.bytes.len)
            for i, b in selfRef.fileInfo.bytes: content[i] = char(b)
            writeFile(path, content)
          else:
            writeFile(path, selfRef.fileInfo.text)
        except IOError:
          ok = false
        if not selfRef.callback.isNil:
          selfRef.callback(if ok: DialogButtonOk else: DialogButtonCancel, ok, path))
