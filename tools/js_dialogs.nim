## Browser file dialog demo (open a text file, save a text file):
##   tools/js/build.sh tools/js_dialogs.nim web
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/components/label
import ../src/nimui/events/mouse_event
import ../src/nimui/runtime_component_builder
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/app_impl
import ../src/nimui/containers/dialogs/open_file_dialog
import ../src/nimui/containers/dialogs/save_file_dialog
import ../src/nimui/containers/dialogs/file_dialog_types
import ../src/nimui/containers/dialogs/dialog_button

const ui = """
<vbox padding="12" style="spacing:10px;">
  <hbox style="spacing:8px;"><button id="openBtn" text="Open text file"/><button id="saveBtn" text="Save text file"/></hbox>
  <label id="result" text="nothing yet" width="360"/>
</vbox>
"""

let app = newAppImpl()
app.init(proc() =
  let root = fromString(ui)
  discard screen.instance().addComponent(root)
  let result = findComponent[Label](root, "result", recursive = true)
  findComponent[Component](root, "openBtn", recursive = true).onClick = proc(e: MouseEvent) =
    var opts = initOpenFileDialogOptions()
    opts.readContents = true
    opts.title = "Pick a file"
    let dlg = newOpenFileDialog(opts)
    dlg.callback = proc(btn: DialogButton, files: seq[SelectedFileInfo]) =
      if btn == DialogButtonOk and files.len > 0: result.text = "opened " & files[0].name & ": " & files[0].text
      else: result.text = "open cancelled"
    dlg.show()
  findComponent[Component](root, "saveBtn", recursive = true).onClick = proc(e: MouseEvent) =
    let dlg = newSaveFileDialog()
    dlg.fileInfo = FileInfo(name: "hello.txt", text: "saved from nimui in the browser")
    dlg.callback = proc(btn: DialogButton, success: bool, path: string) =
      result.text = "save " & (if success: "ok " & path else: "failed")
    dlg.show())
app.start()
