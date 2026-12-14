import std/[strutils, options]
import pixie
import ../src/sdl3
import ../src/ui/core/component
import ../src/ui/core/screen
import ../src/ui/runtime_component_builder
import ../src/ui/components/text_field
import ../src/ui/components/number_stepper
import ../src/ui/components/text_area
import ../src/ui/components/button
import ../src/ui/components/stepper
import ../src/ui/components/option_stepper
import ../src/ui/containers/horizontal_splitter
import ../src/ui/containers/tree_view
import ../src/ui/containers/collapsible
import ../src/ui/containers/table_view
import ../src/ui/components/label
import ../src/ui/containers/scroll_view
import ../src/ui/components/horizontal_scroll
import ../src/ui/constants/scroll_mode
import ../src/ui/constants/scroll_policy
import ../src/ui/events/mouse_event
import ../src/ui/constants/mouse_button
import ../src/ui/components/column
import ../src/ui/components/vertical_scroll
import ../src/ui/components/scroll
import ../src/ui/containers/list_view
import ../src/ui/util/variant
import ../src/ui/events/ui_event
import ../src/ui/data/data_source
import ../src/ui/events/sort_event
import ../src/ui/util/variant
import ../src/ui/backend/app_impl
import ../src/ui/backend/input_impl
import ../src/ui/backend/component_impl
import ../src/ui/events/ui_event
import ../src/ui/data/data_source
import ../src/ui/events/sort_event
import ../src/ui/util/variant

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
app.options.width = 300; app.options.height = 200
app.options.title = "nimui dirty"
var root: Component
app.init(proc() =
  root = fromString("<vbox style=\"padding:10px\"><button id=\"b\" text=\"Hover me\"/><label id=\"l\" text=\"hello\"/></vbox>")
  discard screen.instance().addComponent(root))
proc frames(n: int) =
  for _ in 0 ..< n: app.frame(); delay(8)
var failures = 0
proc check(name: string, ok: bool, info = "") =
  echo (if ok: "PASS  " else: "FAIL  "), name, (if info.len > 0: "  (" & info & ")" else: "")
  if not ok: inc failures
proc pix(x, y: int): string = $app.screenImage[x, y]
proc center(c: Component): (float, float) =
  let (x, y) = c.screenXY()
  (x + c.width() / 2, y + c.height() / 2)

frames(20)
let btn = findComponent[Component](root, "b")
let lbl = findComponent[Label](root, "l")
let (bx, by) = btn.center()
let before = app.renderCount
frames(40)      # ~320ms idle: at most the grace frames of the last change + maybe nothing
check "idle: (almost) no rendering", app.renderCount - before <= 1, $(app.renderCount - before) & " of 40"
let idleImg = pix(int(bx), int(by))
injectMotion(bx, by)
frames(6)
check "mouse move renders again", app.renderCount - before >= 2, $(app.renderCount - before)
check "hover changes the pixels", pix(int(bx), int(by)) != idleImg
let c2 = app.renderCount
frames(30)
check "idle again after hover", app.renderCount - c2 <= 1, $(app.renderCount - c2) & " of 30"
lbl.text = "changed text"
frames(4)
check "property change renders", app.renderCount - c2 >= 1
let c3 = app.renderCount
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
