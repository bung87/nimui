## Native file and folder picker dialogs backed by SDL3 file dialog APIs.

type
  DialogFileFilter* = object
    name*: string
    pattern*: string

  OpenFileDialogOptions* = object
    readContents*: bool
    readAsBinary*: bool
    multiple*: bool
    filters*: seq[DialogFileFilter]
    title*: string
    defaultPath*: string

  OpenFolderDialogOptions* = object
    defaultPath*: string
    title*: string
    multiple*: bool

  SaveFileDialogOptions* = object
    writeAsBinary*: bool
    filters*: seq[DialogFileFilter]
    title*: string
    defaultPath*: string

  OpenFileDialogBase* = ref object of RootObj
    options*: OpenFileDialogOptions
    selectedFiles*: seq[string]
    onSuccess*: proc(files: seq[string]) {.closure.}
    onCancel*: proc() {.closure.}

  OpenFolderDialogBase* = ref object of RootObj
    options*: OpenFolderDialogOptions
    selectedFolders*: seq[string]
    onSuccess*: proc(folders: seq[string]) {.closure.}
    onCancel*: proc() {.closure.}

  OpenFolderDialogImpl* = ref object of OpenFolderDialogBase

  SaveFileDialogBase* = ref object of RootObj
    options*: SaveFileDialogOptions
    selectedPath*: string
    onSuccess*: proc(path: string) {.closure.}
    onCancel*: proc() {.closure.}

proc newOpenFileDialog*(options: OpenFileDialogOptions): OpenFileDialogBase =
  OpenFileDialogBase(options: options, selectedFiles: @[])

proc newOpenFolderDialog*(options: OpenFolderDialogOptions): OpenFolderDialogImpl =
  OpenFolderDialogImpl(options: options, selectedFolders: @[])

proc newSaveFileDialog*(options: SaveFileDialogOptions): SaveFileDialogBase =
  SaveFileDialogBase(options: options, selectedPath: "")

method show*(self: OpenFileDialogBase) {.base.} =
  ## Shows open file dialog; invokes onSuccess or onCancel when closed.
  if not self.onCancel.isNil:
    self.onCancel()

method show*(self: OpenFolderDialogBase) {.base.} =
  if not self.onCancel.isNil:
    self.onCancel()

method show*(self: SaveFileDialogBase) {.base.} =
  if not self.onCancel.isNil:
    self.onCancel()
