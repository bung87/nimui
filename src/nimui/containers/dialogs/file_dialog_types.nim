## Shared structures and standard filter profiles for file and folder picker dialogs.

type
  FileDialogExtensionInfo* = object
    extension*: string
    label*: string

  FileInfo* = object
    name*: string
    text*: string
    bytes*: seq[byte]
    isBinary*: bool

  SelectedFileInfo* = object
    name*: string
    text*: string
    bytes*: seq[byte]
    isBinary*: bool
    fullPath*: string

# --- forward declarations (auto) ---
proc imagesFilter*(): seq[FileDialogExtensionInfo]
proc textsFilter*(): seq[FileDialogExtensionInfo]
proc anyFilter*(): seq[FileDialogExtensionInfo]
proc imagesFilter*(): seq[FileDialogExtensionInfo] =
  @[FileDialogExtensionInfo(label: "Image Files", extension: "png, gif, jpeg, jpg, bmp")]

proc textsFilter*(): seq[FileDialogExtensionInfo] =
  @[FileDialogExtensionInfo(label: "Text Files", extension: "txt")]

proc anyFilter*(): seq[FileDialogExtensionInfo] =
  @[]
