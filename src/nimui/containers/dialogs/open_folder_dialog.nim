## Open folder dialog selecting directories from the local filesystem.

import ./dialog_button
import ./file_dialog_types
import ../../backend/file_dialog_hooks

type
  OpenFolderDialogOptions* = object
    defaultPath*: string
    title*: string
    multiple*: bool

# --- forward declarations (auto) ---
proc initOpenFolderDialogOptions*(): OpenFolderDialogOptions
proc initOpenFolderDialogOptions*(): OpenFolderDialogOptions =
  OpenFolderDialogOptions(
    defaultPath: "",
    title: "Open Folder",
    multiple: false
  )

type
  OpenFolderDialog* = ref object of RootObj
    options*: OpenFolderDialogOptions
    selectedFolders*: seq[string]
    callback*: proc(btn: DialogButton, folders: seq[string]) {.closure.}

proc newOpenFolderDialog*(options: OpenFolderDialogOptions = initOpenFolderDialogOptions()): OpenFolderDialog =
  OpenFolderDialog(
    options: options,
    selectedFolders: @[],
    callback: nil
  )

proc show*(self: OpenFolderDialog) =
  let selfRef = self
  requestFileDialog(fdOpenFolder, self.options.title, @[], self.options.defaultPath, self.options.multiple,
    proc(paths: seq[string], cancelled: bool) =
      if cancelled:
        if not selfRef.callback.isNil: selfRef.callback(DialogButtonCancel, @[])
      else:
        selfRef.selectedFolders = paths
        if not selfRef.callback.isNil: selfRef.callback(DialogButtonOk, paths))
