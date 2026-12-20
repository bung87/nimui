## Port of FileDialogsView: the three ways (long / medium / short) of opening and saving image and text files.
import std/options
import ../../../src/nimui/containers/dialogs/[dialogs, dialog_button, message_box, file_dialog_types, open_file_dialog, save_file_dialog]
import ../../../src/nimui/containers/tab_view
import ../../../src/nimui/components/[image, text_area]
import ../../../src/nimui/toolkit_assets
import ../../../src/nimui/backend/message_box_base
import ../view_registry
import ../../../src/nimui/assets/image_info
import ./util

proc bytesToString(b: seq[byte]): string =
  result = newString(b.len)
  for i, c in b: result[i] = char(c)

proc stringToBytes(s: string): seq[byte] =
  result = newSeq[byte](s.len)
  for i, c in s: result[i] = byte(c)

proc fileDialogs(root: Component) =
  var byteData: seq[byte] = @[]
  var haveBytes = false
  let bytesView = findAs[Image](root, "bytesDataView")
  let textView = findAs[TextArea](root, "textDataView")
  let tabs = findAs[TabView](root, "dataViewTabs")

  proc updateTabs(bytes: Option[seq[byte]], text: Option[string]) =
    var bytesV: seq[byte]
    var textV: string
    var indexToSelect = 0
    if bytes.isSome and text.isNone:
      bytesV = bytes.get()
      textV = bytesToString(bytesV)
      indexToSelect = 0
    elif bytes.isNone and text.isSome:
      textV = text.get()
      bytesV = stringToBytes(textV)
      indexToSelect = 1
    else:
      bytesV = if bytes.isSome: bytes.get() else: @[]
      textV = if text.isSome: text.get() else: ""
    byteData = bytesV
    haveBytes = true
    textView.text = textV
    bytesView.resource = newVariant()
    try:
      instance().imageFromBytes(bytesToString(bytesV), proc(info: ImageInfo) =
        if not info.data.isNil:
          try: bytesView.applyImageInfo(info)
          except CatchableError: discard)
    except CatchableError: discard
    tabs.pageIndex = indexToSelect

  proc imageOptions(title: string): OpenFileDialogOptions =
    result = initOpenFileDialogOptions()
    result.readContents = true
    result.title = title
    result.readAsBinary = true
    result.extensions = imagesFilter()

  proc textOptions(title: string): OpenFileDialogOptions =
    result = initOpenFileDialogOptions()
    result.readContents = true
    result.title = title
    result.readAsBinary = false
    result.extensions = textsFilter()

  proc saved() = discard messageBox("File saved!", "Save Result", MessageBoxType.Info)
  proc needFile(): bool =
    if haveBytes: return false
    discard messageBox("You must open a file before trying to save one", "Problem Saving", MessageBoxType.Error)
    true

  # --- open image: long / medium / short
  root.onClick("openImageFile", proc(e: MouseEvent) =
    let d = newOpenFileDialog(imageOptions("Open Image File"))
    d.callback = proc(btn: DialogButton, files: seq[SelectedFileInfo]) =
      if btn == DialogButtonOk and files.len > 0: updateTabs(some(files[0].bytes), none(string))
    d.show())
  root.onClick("openImageFile2", proc(e: MouseEvent) =
    openFile(proc(btn: DialogButton, files: seq[SelectedFileInfo]) =
      if btn == DialogButtonOk and files.len > 0: updateTabs(some(files[0].bytes), none(string))
    , imageOptions("Open Image File")))
  root.onClick("openImageFile3", proc(e: MouseEvent) =
    openBinaryFile("Open Image File", imagesFilter(), proc(f: SelectedFileInfo) =
      updateTabs(some(f.bytes), none(string))))

  # --- open text: long / medium / short
  root.onClick("openTextFile", proc(e: MouseEvent) =
    let d = newOpenFileDialog(textOptions("Open Text File"))
    d.callback = proc(btn: DialogButton, files: seq[SelectedFileInfo]) =
      if btn == DialogButtonOk and files.len > 0: updateTabs(none(seq[byte]), some(files[0].text))
    d.show())
  root.onClick("openTextFile2", proc(e: MouseEvent) =
    openFile(proc(btn: DialogButton, files: seq[SelectedFileInfo]) =
      if btn == DialogButtonOk and files.len > 0: updateTabs(none(seq[byte]), some(files[0].text))
    , textOptions("Open Text File")))
  root.onClick("openTextFile3", proc(e: MouseEvent) =
    openTextFile("Open Image File", textsFilter(), proc(f: SelectedFileInfo) =
      updateTabs(none(seq[byte]), some(f.text))))

  # --- save image: long / medium / short
  proc imageSaveOptions(): SaveFileDialogOptions =
    result = initSaveFileDialogOptions()
    result.title = "Save Image File"
    result.writeAsBinary = true
    result.extensions = imagesFilter()
  proc textSaveOptions(): SaveFileDialogOptions =
    result = initSaveFileDialogOptions()
    result.title = "Save Text File"
    result.writeAsBinary = false
    result.extensions = textsFilter()

  root.onClick("saveImageFile", proc(e: MouseEvent) =
    if needFile(): return
    let d = newSaveFileDialog(imageSaveOptions())
    d.callback = proc(btn: DialogButton, success: bool, path: string) =
      if btn == DialogButtonOk: saved()
    d.fileInfo = FileInfo(name: "My Image File.png", bytes: byteData, isBinary: true)
    d.show())
  root.onClick("saveImageFile2", proc(e: MouseEvent) =
    if needFile(): return
    saveFile(proc(btn: DialogButton, success: bool, path: string) =
      if success: saved()
    , FileInfo(name: "My Image File.png", bytes: byteData, isBinary: true), imageSaveOptions()))
  root.onClick("saveImageFile3", proc(e: MouseEvent) =
    if needFile(): return
    saveBinaryFile("Save Image File", imagesFilter(), FileInfo(name: "My Image File.png", bytes: byteData, isBinary: true),
      proc(success: bool, path: string) =
        if success: saved()))

  # --- save text: long / medium / short
  root.onClick("saveTextFile", proc(e: MouseEvent) =
    let d = newSaveFileDialog(textSaveOptions())
    d.callback = proc(btn: DialogButton, success: bool, path: string) =
      if btn == DialogButtonOk: saved()
    d.fileInfo = FileInfo(name: "My Text File.txt", text: textView.text)
    d.show())
  root.onClick("saveTextFile2", proc(e: MouseEvent) =
    saveFile(proc(btn: DialogButton, success: bool, path: string) =
      if success: saved()
    , FileInfo(name: "My Text File.txt", text: textView.text), textSaveOptions()))
  root.onClick("saveTextFile3", proc(e: MouseEvent) =
    saveTextFile("Save Text File", textsFilter(), FileInfo(name: "My Text File.txt", text: textView.text),
      proc(success: bool, path: string) =
        if success: saved()))

proc registerFileDialogViews*() =
  registerView("FileDialogsView", fileDialogs)
