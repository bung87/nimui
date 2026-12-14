## High-level convenience facade for spawning modal dialogues, alerts, confirmations, and file choosers.

import ../../core/component
export component
import ./dialog_button
import ./dialog
import ./message_box
import ../../backend/message_box_base
import ./file_dialog_types
import ./open_file_dialog
import ./save_file_dialog
import ./open_folder_dialog

proc messageBox*(message: string, title: string = "Message", msgType: MessageBoxType = MessageBoxType.Info,
                modal: bool = true, callback: proc(btn: DialogButton) {.closure.} = nil): MessageBox =
  result = newMessageBox(message, title, msgType)
  result.modal = modal
  if not callback.isNil:
    result.onDialogClosed(callback)
  result.showDialog(modal)

proc dialog*(contents: Component, title: string = "Dialog", buttons: DialogButton = DialogButtonOk,
             modal: bool = true, callback: proc(btn: DialogButton) {.closure.} = nil): Dialog =
  result = newDialog()
  result.title = title
  result.buttons = buttons
  result.modal = modal
  discard result.addComponent(contents)
  if not callback.isNil:
    result.onDialogClosed(callback)
  result.showDialog(modal)

proc openFile*(callback: proc(btn: DialogButton, files: seq[SelectedFileInfo]) {.closure.},
               options: OpenFileDialogOptions = initOpenFileDialogOptions()) =
  let d = newOpenFileDialog(options)
  d.callback = callback
  d.show()

proc openTextFile*(title: string = "Open Text File",
                   fileTypes: seq[FileDialogExtensionInfo] = textsFilter(),
                   callback: proc(file: SelectedFileInfo) {.closure.}) =
  var opts = initOpenFileDialogOptions()
  opts.readContents = true
  opts.readAsBinary = false
  opts.multiple = false
  opts.extensions = fileTypes
  opts.title = title

  openFile(proc(btn: DialogButton, files: seq[SelectedFileInfo]) =
    if btn == DialogButtonOk and files.len > 0 and not callback.isNil:
      callback(files[0])
  , opts)

proc openBinaryFile*(title: string = "Open Binary File",
                     fileTypes: seq[FileDialogExtensionInfo] = anyFilter(),
                     callback: proc(file: SelectedFileInfo) {.closure.}) =
  var opts = initOpenFileDialogOptions()
  opts.readContents = true
  opts.readAsBinary = true
  opts.multiple = false
  opts.extensions = fileTypes
  opts.title = title

  openFile(proc(btn: DialogButton, files: seq[SelectedFileInfo]) =
    if btn == DialogButtonOk and files.len > 0 and not callback.isNil:
      callback(files[0])
  , opts)

proc saveFile*(callback: proc(btn: DialogButton, success: bool, path: string) {.closure.},
               fileInfo: FileInfo, options: SaveFileDialogOptions = initSaveFileDialogOptions()) =
  let d = newSaveFileDialog(options)
  d.fileInfo = fileInfo
  d.callback = callback
  d.show()

proc saveTextFile*(title: string = "Save Text File",
                   fileTypes: seq[FileDialogExtensionInfo] = textsFilter(),
                   fileInfo: FileInfo,
                   callback: proc(success: bool, path: string) {.closure.} = nil) =
  var opts = initSaveFileDialogOptions()
  opts.writeAsBinary = false
  opts.extensions = fileTypes
  opts.title = title

  saveFile(proc(btn: DialogButton, success: bool, path: string) =
    if not callback.isNil: callback(success, path)
  , fileInfo, opts)

proc saveBinaryFile*(title: string = "Save Binary File",
                     fileTypes: seq[FileDialogExtensionInfo] = anyFilter(),
                     fileInfo: FileInfo,
                     callback: proc(success: bool, path: string) {.closure.} = nil) =
  var opts = initSaveFileDialogOptions()
  opts.writeAsBinary = true
  opts.extensions = fileTypes
  opts.title = title

  saveFile(proc(btn: DialogButton, success: bool, path: string) =
    if not callback.isNil: callback(success, path)
  , fileInfo, opts)
