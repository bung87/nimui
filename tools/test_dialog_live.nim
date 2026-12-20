import std/[strutils, options]
import pixie except Image
import ../src/nimui/sdl3 except Window, WindowEvent
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/runtime_component_builder
import ../src/nimui/backend/app_impl
import ../src/nimui/backend/input_impl
import ../src/nimui/backend/component_impl
import ../src/nimui/backend/dialog_base
import ../src/nimui/containers/dialogs/message_box
import ../src/nimui/containers/dialogs/dialog
import ../src/nimui/containers/dialogs/dialog_button
import ../src/nimui/containers/dialogs/collapsible_dialog
import ../src/nimui/containers/dialogs/open_file_dialog
import ../src/nimui/containers/dialogs/save_file_dialog
import ../src/nimui/containers/dialogs/open_folder_dialog
import ../src/nimui/containers/dialogs/file_dialog_types
import ../src/nimui/containers/dialogs/dialogs
import ../src/nimui/backend/file_dialog_hooks
import ../src/nimui/components/image
import std/os except FileInfo
import ../src/nimui/components/label
import ../src/nimui/components/button
import ../src/nimui/events/ui_event

proc injectMotion(x, y: float) =
  var e: sdl3.Event
  e.motion.`type` = EVENT_MOUSE_MOTION; e.motion.x = x; e.motion.y = y
  discard pushEvent(e)
proc injectButton(down: bool, x, y: float) =
  var e: sdl3.Event
  e.button.`type` = if down: EVENT_MOUSE_BUTTON_DOWN else: EVENT_MOUSE_BUTTON_UP
  e.button.button = 1; e.button.down = down; e.button.x = x; e.button.y = y
  discard pushEvent(e)

let app = newAppImpl()
app.options.width = 520; app.options.height = 360
app.options.title = "nimui dialogs"
app.init(proc() =
  discard screen.instance().addComponent(newLabel("background content")))
proc frames(n: int) =
  for _ in 0 ..< n: app.frame(); delay(8)
proc center(c: Component): (float, float) =
  let (x, y) = c.screenXY()
  (x + c.width() / 2, y + c.height() / 2)
proc clickAt(x, y: float) =
  injectMotion(x, y); frames(2)
  injectButton(true, x, y); frames(2)
  injectButton(false, x, y); frames(4)
var failures = 0
proc check(name: string, ok: bool, info = "") =
  echo (if ok: "PASS  " else: "FAIL  "), name, (if info.len > 0: "  (" & info & ")" else: "")
  if not ok: inc failures
proc onScreen(c: Component): bool = c in screen.instance().rootComponents

frames(6)
block:
  let m0 = newMessageBox("quick", "Message", MessageBoxType.Question)
  var got = ""
  m0.registerEvent(EventDialogClosed, proc(e: DialogEvent) = got &= string(e.button) & ";")
  m0.showDialog(true); frames(10)
  let (qx, qy) = m0.dialogFooter.childComponents[1].center()
  clickAt(qx, qy)
  echo "  no-drag click result: ", got
let mb = newMessageBox("Do you want to save your changes?", "Message", MessageBoxType.Question)
var closedBtn = ""
mb.registerEvent(EventDialogClosed, proc(e: DialogEvent) =
    closedBtn = string(e.button))
mb.showDialog(true)
frames(10)
check "dialog on screen", onScreen(mb)
check "modal overlay on screen", mb.overlay != nil and onScreen(mb.overlay)
check "dialog centered horizontally", abs((mb.left + mb.width() / 2) - 260) < 6, $mb.left & " w=" & $mb.width()
check "question title localised via strings", mb.dialogTitleLabel.getTextDisplay().text == "Question", mb.dialogTitleLabel.getTextDisplay().text
let btns = mb.dialogFooter.childComponents
check "three buttons Yes/No/Cancel", btns.len == 3, $btns.len
check "button label localised", findComponent[Label](btns[0], "").getTextDisplay().text == "Yes", findComponent[Label](btns[0], "").getTextDisplay().text
app.screenImage.writeFile("/tmp/dlg_a.png")
# drag by title
let (tx, ty) = mb.dialogTitleLabel.center()
let l0 = mb.left; let t0 = mb.top
injectMotion(tx, ty); frames(2)
injectButton(true, tx, ty); frames(2)
for i in 1 .. 4: (injectMotion(tx - 15 * float(i), ty + 10 * float(i)); frames(2))
injectButton(false, tx - 60, ty + 40); frames(3)
check "dialog drags by title", abs((mb.left - l0) + 60) < 4 and abs((mb.top - t0) - 40) < 4, $(mb.left - l0) & "," & $(mb.top - t0)
# click 'No'
let (nx, ny) = btns[1].center()
app.screenImage.writeFile("/tmp/dlg_c.png")
clickAt(nx, ny)
check "closed event carries button", closedBtn == "{{no}}", closedBtn
check "selectedButton set", string(mb.selectedButton) == "{{no}}"
check "dialog removed", not onScreen(mb)
# info box closes with OK; closable X
let info = newMessageBox("All done", "Message", MessageBoxType.Info)
var cb2 = ""
info.registerEvent(EventDialogClosed, proc(e: DialogEvent) = cb2 = string(e.button))
info.showDialog(true); frames(10)
check "info dialog single OK button", info.dialogFooter.childComponents.len == 1
let (cx, cy) = info.dialogCloseButton.center()
clickAt(cx, cy)
check "close X cancels", cb2 == "{{cancel}}", cb2
# non-modal custom dialog
let d = newDialog()
d.title = "Custom"
d.buttons = DialogButtonOk | DialogButtonCancel
d.defaultButton = string(DialogButtonOk)
discard d.addComponent(newLabel("custom body"))
d.showDialog(false); frames(10)
check "non-modal has no overlay", d.overlay == nil
check "custom dialog shown with 2 buttons", onScreen(d) and d.dialogFooter.childComponents.len == 2
check "default button emphasized", d.dialogFooter.childComponents[0].hasClass("emphasized")
app.screenImage.writeFile("/tmp/dlg_b.png")
# ---- collapsible dialog
let cd = newCollapsibleDialog("Collapsible")
discard cd.addComponent(newLabel("some body text that makes this taller"))
cd.buttons = DialogButtonOk
cd.showDialog(false); frames(12)
let mm = findComponent[Image](Component(cd), "dialog-minmax-button")
check "minmax button added to title", mm != nil and mm.hasClass("dialog-minimize-button")
let h0 = cd.height()
let (mmx, mmy) = mm.center()
clickAt(mmx, mmy)
check "minimize collapses body", cd.minimized and cd.dialogContent.hidden and cd.height() < h0, $cd.height() & " < " & $h0
check "minimized swaps icon class", mm.hasClass("dialog-maximize-button")
app.screenImage.writeFile("/tmp/dlg_min.png")
let (mmx2, mmy2) = mm.center()
clickAt(mmx2, mmy2)
check "maximize restores body", not cd.minimized and not cd.dialogContent.hidden and abs(cd.height() - h0) < 1, $cd.height()
cd.hideDialog(DialogButtonCancel)

# ---- file dialogs through the hook; results are delivered from another thread like SDL does
var thr: Thread[(int, string, bool)]
proc deliverLater(a: (int, string, bool)) {.thread.} =
  sleep(50)
  deliverFileDialogResult(a[0], cstring(a[1]), a[2])
var nextResult = ""
var nextCancel = false
var lastKind: FileDialogKind
var lastFilters: seq[FileDialogFilter]
var lastDefault = ""
fileDialogHook = proc(kind: FileDialogKind, id: int, title: string, filters: seq[FileDialogFilter], defaultLocation: string, multiple: bool) =
  lastKind = kind; lastFilters = filters; lastDefault = defaultLocation
  createThread(thr, deliverLater, (id, nextResult, nextCancel))
proc waitFor(cond: proc(): bool) =
  for _ in 0 ..< 60:
    if cond(): return
    frames(2)
writeFile("/tmp/nimui_open_test.txt", "hello from file")
nextResult = "/tmp/nimui_open_test.txt"
var gotText = ""
var gotBtn = ""
var gotName = ""
var opts = initOpenFileDialogOptions()
opts.readContents = true
opts.extensions = @[FileDialogExtensionInfo(label: "Text", extension: "txt, md")]
openFile(proc(btn: DialogButton, files: seq[SelectedFileInfo]) =
  gotBtn = string(btn)
  if files.len > 0: gotText = files[0].text; gotName = files[0].name, opts)
waitFor(proc(): bool = gotBtn.len > 0)
check "open dialog returns file text", gotBtn == "{{ok}}" and gotText == "hello from file", gotBtn & " / " & gotText
check "open dialog gives file name", gotName == "nimui_open_test.txt", gotName
check "extension list becomes SDL pattern", lastKind == fdOpenFile and lastFilters.len == 1 and lastFilters[0].pattern == "txt;md", $lastFilters
# cancelled
nextResult = ""; nextCancel = true
var cancelBtn = ""
openFile(proc(btn: DialogButton, files: seq[SelectedFileInfo]) = cancelBtn = string(btn), initOpenFileDialogOptions())
waitFor(proc(): bool = cancelBtn.len > 0)
check "cancelled dialog reports Cancel", cancelBtn == "{{cancel}}", cancelBtn
# save
removeFile("/tmp/nimui_save_test.txt")
nextResult = "/tmp/nimui_save_test.txt"; nextCancel = false
var saved = false
var savedPath = ""
saveTextFile("Save", textsFilter(), file_dialog_types.FileInfo(name: "note.txt", text: "saved content"),
             proc(success: bool, path: string) =
  saved = success; savedPath = path)
waitFor(proc(): bool = savedPath.len > 0)
check "save dialog writes the file", saved and fileExists("/tmp/nimui_save_test.txt") and readFile("/tmp/nimui_save_test.txt") == "saved content", savedPath
check "save dialog proposes the file name", lastKind == fdSaveFile and lastDefault == "note.txt", lastDefault
# folder
nextResult = "/tmp"
var folders: seq[string]
let fd = newOpenFolderDialog()
fd.callback = proc(btn: DialogButton, f: seq[string]) = folders = f
fd.show()
waitFor(proc(): bool = folders.len > 0)
check "folder dialog returns folder", folders == @["/tmp"], $folders
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
