import std/[strutils, options]
import pixie
import ../src/nimui/sdl3
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/runtime_component_builder
import ../src/nimui/components/text_field
import ../src/nimui/components/number_stepper
import ../src/nimui/components/text_area
import ../src/nimui/components/button
import ../src/nimui/components/stepper
import ../src/nimui/components/option_stepper
import ../src/nimui/containers/horizontal_splitter
import ../src/nimui/containers/tree_view
import ../src/nimui/containers/collapsible
import ../src/nimui/containers/table_view
import ../src/nimui/components/label
import ../src/nimui/containers/scroll_view
import ../src/nimui/components/horizontal_scroll
import ../src/nimui/constants/scroll_mode
import ../src/nimui/constants/scroll_policy
import ../src/nimui/events/mouse_event
import ../src/nimui/components/switch
import ../src/nimui/containers/side_bar
import ../src/nimui/components/button
import ../src/nimui/events/animation_event
import ../src/nimui/constants/mouse_button
import ../src/nimui/components/column
import ../src/nimui/components/vertical_scroll
import ../src/nimui/components/scroll
import ../src/nimui/containers/list_view
import ../src/nimui/util/variant
import ../src/nimui/events/ui_event
import ../src/nimui/data/data_source
import ../src/nimui/events/sort_event
import ../src/nimui/util/variant
import ../src/nimui/backend/app_impl
import ../src/nimui/backend/input_impl
import ../src/nimui/backend/component_impl
import ../src/nimui/events/ui_event
import ../src/nimui/data/data_source
import ../src/nimui/events/sort_event
import ../src/nimui/util/variant

var keep: seq[string]
proc injectMotion(x, y: float) =
  var e: sdl3.Event
  e.motion.`type` = EVENT_MOUSE_MOTION; e.motion.x = x; e.motion.y = y
  discard pushEvent(e)
proc injectButton(down: bool, x, y: float, btn: uint8 = 1) =
  var e: sdl3.Event
  e.button.`type` = if down: EVENT_MOUSE_BUTTON_DOWN else: EVENT_MOUSE_BUTTON_UP
  e.button.button = btn; e.button.down = down; e.button.x = x; e.button.y = y
  discard pushEvent(e)
proc injectText(s: string) =
  keep.add s
  var e: sdl3.Event
  e.text.`type` = EVENT_TEXT_INPUT
  e.text.text = keep[^1].cstring
  discard pushEvent(e)
proc injectKey(down: bool, key: uint32, scancode: int, md: uint32 = 0) =
  var e: sdl3.Event
  e.key.`type` = if down: EVENT_KEY_DOWN else: EVENT_KEY_UP
  e.key.down = down
  e.key.key = key
  e.key.scancode = cast[type(e.key.scancode)](scancode)
  e.key.`mod` = cast[type(e.key.`mod`)](md)
  discard pushEvent(e)



let app = newAppImpl()
app.options.width = 400; app.options.height = 300
var content: Component
app.init(proc() =
  content = fromString("<vbox id=\"content\" width=\"100%\" height=\"100%\"><label text=\"Main content\"/></vbox>")
  discard screen.instance().addComponent(content))
proc frames(n: int) =
  for _ in 0 ..< n: app.frame(); delay(25)
var failures = 0
proc check(name: string, ok: bool, info = "") =
  echo (if ok: "PASS  " else: "FAIL  "), name, (if info.len > 0: "  (" & info & ")" else: "")
  if not ok: inc failures
proc mk(pos, meth: string, modal = false): SideBar =
  SideBar(fromString("<sidebar id=\"sb\" position=\"" & pos & "\" method=\"" & meth & "\" modal=\"" & $modal & "\" width=\"150\" height=\"100%\"><vbox style=\"padding:10px\"><label text=\"Menu\"/><button id=\"closeSideBar\" text=\"Close\"/></vbox></sidebar>"))
frames(20)
check "content starts at 0, full width", content.left == 0.0 and content.width() == 400.0, $content.left & " " & $content.width()

# --- left / shift
var sb = mk("left", "shift")
check "xml: position/method parsed", sb.position == "left" and sb.`method` == "shift"
sb.show(); frames(40)
check "left: sidebar active", gActiveSideBar == sb
check "left: docked at x=0", sb.left == 0.0, $sb.left
check "left: content shifted right by the bar width", content.left == 150.0, $content.left
check "left: sidebar visible", not sb.hidden
sb.hide(); frames(40)
check "left: closed -> content restored", content.left == 0.0, $content.left
check "left: no active sidebar", gActiveSideBar.isNil
check "left: sidebar hidden", sb.hidden

# --- close button
sb = mk("left", "shift")
sb.show(); frames(40)
let cb = findComponent[Component](sb, "closeSideBar")
let (cx, cy) = (cb.screenXY()[0] + 10, cb.screenXY()[1] + 10)
injectMotion(cx, cy); frames(2)
injectButton(true, cx, cy); frames(2); injectButton(false, cx, cy); frames(40)
check "close button hides the sidebar", sb.hidden and gActiveSideBar.isNil and content.left == 0.0

# --- right / shift
sb = mk("right", "shift")
sb.show(); frames(40)
check "right: docked at the right edge", sb.left == 250.0, $sb.left
check "right: content shifted left", content.left == -150.0, $content.left
sb.hide(); frames(40)
check "right: restored", content.left == 0.0 and sb.hidden, $content.left

# --- squash
sb = mk("left", "squash")
sb.show(); frames(40)
check "squash: content narrowed", content.width() == 250.0 and content.left == 150.0, $content.left & " " & $content.width()
sb.hide(); frames(40)
check "squash: restored", content.width() == 400.0 and content.left == 0.0, $content.width()

# --- top
sb = SideBar(fromString("<sidebar position=\"top\" method=\"shift\" width=\"100%\" height=\"80\"><label text=\"Top\"/></sidebar>"))
sb.show(); frames(40)
check "top: docked at y=0", sb.top == 0.0, $sb.top
check "top: content shifted down", content.top == 80.0, $content.top
sb.hide(); frames(40)
check "top: restored", content.top == 0.0 and sb.hidden, $content.top

# --- modal overlay
sb = mk("left", "shift", true)
sb.show(); frames(40)
check "modal: overlay created and visible", not sb.overlay.isNil and not sb.overlay.hidden
let (ox, oy) = (350.0, 150.0)
injectMotion(ox, oy); frames(2)
injectButton(true, ox, oy); frames(2); injectButton(false, ox, oy); frames(40)
check "modal: clicking the overlay closes the sidebar", sb.hidden and gActiveSideBar.isNil, $sb.hidden
check "modal: overlay hidden", sb.overlay.hidden

# --- switching sidebars
let a = mk("left", "shift")
let b2 = SideBar(fromString("<sidebar position=\"right\" method=\"shift\" width=\"100\" height=\"100%\"><label text=\"B\"/></sidebar>"))
a.show(); frames(40)
b2.show(); frames(50)
check "switching: second becomes active, first hidden", gActiveSideBar == b2 and a.hidden, $a.hidden
check "switching: content follows the active bar", content.left == -100.0, $content.left
b2.hide(); frames(40)
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
