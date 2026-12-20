## Open file dialog choosing existing files from the filesystem or browser environment.

import std/options
import ./dialog_button
import ./dialog
import ./file_dialog_types
import std/os except FileInfo
import std/strutils
import ../../backend/file_dialog_hooks
when defined(js):
  import ../../util/html5/file_selector

type
  OpenFileDialogOptions* = object
    readContents*: bool
    readAsBinary*: bool
    multiple*: bool
    extensions*: seq[FileDialogExtensionInfo]
    title*: string

# --- forward declarations (auto) ---
proc initOpenFileDialogOptions*(): OpenFileDialogOptions
proc initOpenFileDialogOptions*(): OpenFileDialogOptions =
  OpenFileDialogOptions(
    readContents: false,
    readAsBinary: false,
    multiple: false,
    extensions: @[],
    title: "Open File"
  )

type
  OpenFileDialog* = ref object of RootObj
    options*: OpenFileDialogOptions
    selectedFiles*: seq[SelectedFileInfo]
    callback*: proc(btn: DialogButton, files: seq[SelectedFileInfo]) {.closure.}

proc newOpenFileDialog*(options: OpenFileDialogOptions = initOpenFileDialogOptions()): OpenFileDialog =
  OpenFileDialog(
    options: options,
    selectedFiles: @[],
    callback: nil
  )

proc show*(self: OpenFileDialog) =
  when defined(js):
    let sel = newFileSelector()
    let mode = if self.options.readContents: (if self.options.readAsBinary: ReadMode.Binary else: ReadMode.Text) else: ReadMode.None
    sel.selectFile(proc(cancelled: bool, files: seq[SelectedFileInfo]) =
      if cancelled:
        if not self.callback.isNil: self.callback(DialogButtonCancel, @[])
      else:
        self.selectedFiles = files
        if not self.callback.isNil: self.callback(DialogButtonOk, files)
    , mode, self.options.multiple, self.options.extensions)
  else:
    var filters: seq[FileDialogFilter]
    for e in self.options.extensions:
      filters.add (name: e.label, pattern: extensionsToPattern(e.extension))
    let selfRef = self
    requestFileDialog(fdOpenFile, self.options.title, filters, "", self.options.multiple,
      proc(paths: seq[string], cancelled: bool) =
        if cancelled:
          if not selfRef.callback.isNil: selfRef.callback(DialogButtonCancel, @[])
          return
        var files: seq[SelectedFileInfo]
        for path in paths:
          var info = SelectedFileInfo(name: extractFilename(path), fullPath: path, isBinary: selfRef.options.readAsBinary)
          if selfRef.options.readContents:
            try:
              let content = readFile(path)
              if selfRef.options.readAsBinary:
                info.bytes = newSeq[byte](content.len)
                for i, ch in content: info.bytes[i] = byte(ch)
              else:
                info.text = content
            except IOError: discard
          files.add info
        selfRef.selectedFiles = files
        if not selfRef.callback.isNil: selfRef.callback(DialogButtonOk, files))
