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
import ../src/nimui/focus/focus_manager
import ../src/nimui/components/text_area
import ../src/nimui/containers/horizontal_splitter
import ../src/nimui/events/mouse_event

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
app.options.title = "nimui lifecycle"
var root: Component
app.init(proc() =
  root = fromString("""<vbox style="padding:10px;spacing:6px;" width="100%" height="100%">
    <textarea id="ta1" width="300" height="60"/>
    <textarea id="ta2" width="300" height="60"/>
    <horizontal-splitter id="sp" width="300" height="60"><box id="pa" width="100"/><box id="pb" width="100"/></horizontal-splitter>
  </vbox>""")
  discard screen.instance().addComponent(root))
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

frames(8)
# --- FocusManager: a disposed focused component must not be used (was a SIGSEGV in dispatch(EventFocusOut))
let ta1 = findComponent[TextArea](root, "ta1")
let ta2 = findComponent[TextArea](root, "ta2")
let fm = focus_manager.instance()
fm.focus = ta1
check "focus set", fm.focus == Component(ta1)
discard screen.instance().removeComponent(ta1, false)      # removed without clearing the focus (a closed form dialog)
ta1.disposeComponent()
check "disposed focus reads as nil", fm.focus.isNil
fm.focus = ta1       # re-focusing a disposed component and then moving focus away must not touch it either
fm.focus = ta2
check "focus moves on after a disposed focused component", fm.focus == Component(ta2)
# --- MessageBox callbacks run
var got = ""
let mb = messageBox("Save the changes?", "Message", MessageBoxType.Question, true, proc(btn: DialogButton) = got = string(btn))
frames(10)
check "message box shown", onScreen(mb)
let (bx, by) = mb.dialogFooter.childComponents[0].center()
clickAt(bx, by); frames(8)
check "messageBox callback runs when a button closes it", got.len > 0, got
# --- Dialog closed before its deferred callLater calls ran
let d2 = newMessageBox("quick", "Message", MessageBoxType.Info)
d2.showDialog(true)
d2.hideDialog(DialogButtonCancel)      # closed before showDialog's deferred centering calls ran
frames(12)
check "dialog closed right after showDialog: the deferred callbacks are harmless", not onScreen(d2) or d2.isDisposed
# --- splitter gripper hover follows the pointer
let sp = findComponent[HorizontalSplitter](root, "sp")
let g = sp.childComponents[1]
let (gx, gy) = g.center()
injectMotion(gx, gy); frames(4)
check "gripper gets :hover on mouse over", g.hasClass(":hover")
injectMotion(gx, gy + 150); frames(4)
check "gripper loses :hover when the pointer leaves", not g.hasClass(":hover")
# after a drag that ends away from the gripper
injectMotion(gx, gy); frames(2); injectButton(true, gx, gy); frames(2)
injectMotion(gx + 40, gy + 120); frames(2); injectButton(false, gx + 40, gy + 120); frames(4)
check "no stale :hover after a drag ended elsewhere", not g.hasClass(":hover")
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
