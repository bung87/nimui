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
import ../src/nimui/components/drop_down
import ../src/nimui/components/popups/color_picker_popup
import ../src/nimui/components/color_picker
import ../src/nimui/components/calendar
import ../src/nimui/components/date_helpers
import ../src/nimui/components/text_field
import ../src/nimui/containers/calendar_view
import ../src/nimui/containers/side_bar
import ../src/nimui/containers/box
import ../src/nimui/components/label
import ../src/nimui/util/color except fromString
from ../src/nimui/util/color import nil
import ../src/nimui/containers/list_view
import ../src/nimui/util/variant
import ../src/nimui/events/ui_event
import std/[sequtils, strutils]
import ../src/nimui/data/data_source
import ../src/nimui/backend/app_impl
import ../src/nimui/backend/input_impl
import ../src/nimui/backend/component_impl
import ../src/nimui/events/ui_event
import std/[sequtils, strutils]
import ../src/nimui/data/data_source

var keep: seq[string]
proc injectMotion(x, y: float) =
  var e: sdl3.Event
  e.motion.`type` = EVENT_MOUSE_MOTION; e.motion.x = x; e.motion.y = y
  discard pushEvent(e)
proc injectButton(down: bool, x, y: float) =
  var e: sdl3.Event
  e.button.`type` = if down: EVENT_MOUSE_BUTTON_DOWN else: EVENT_MOUSE_BUTTON_UP
  e.button.button = 1; e.button.down = down; e.button.x = x; e.button.y = y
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
app.options.width = 420; app.options.height = 480
app.options.title = "nimui color popup"
var root: Component
app.init(proc() =
  root = fromString("""
<vbox style="padding:8px; spacing:8px;">
  <color-picker-popup id="pop"/>
  <color-picker-popup id="pop2" liveTracking="false"/>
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
  injectButton(false, x, y); frames(3)
proc click(c: Component, dx = 0.0) =
  let (x, y) = c.center()
  clickAt(x + dx, y)
proc typeText(s: string) = injectText(s); frames(3)
proc key(code: uint32, sc: int, md: uint32 = 0) =
  injectKey(true, code, sc, md); frames(2)
  injectKey(false, code, sc, md); frames(2)
const
  ctrl = 0x40'u32
  shift = 0x01'u32
proc backspace() = key(8, 42)
proc left(md: uint32 = 0) = key(0x40000050'u32, 80, md)
proc right(md: uint32 = 0) = key(0x4000004F'u32, 79, md)
proc home() = key(0x4000004A'u32, 74)
proc endk() = key(0x4000004D'u32, 77)
proc del() = key(127, 76)
proc ctrlKey(ch: char) = key(uint32(ch), 0, ctrl)

var failures = 0
proc check(name: string, ok: bool, info = "") =
  echo (if ok: "PASS  " else: "FAIL  "), name, (if info.len > 0: "  (" & info & ")" else: "")
  if not ok: inc failures
proc onScreen(c: Component): bool = c in screen.instance().rootComponents
proc waitMs(ms: int) =
  for _ in 0 ..< (ms div 16 + 1): app.frame(); delay(16)
frames(10)

echo "root=", root != nil, " children=", (if root != nil: root.childComponents.len else: -1)
for c in root.childComponents: echo "  child ", c.id, " ", c.nodeName
let pop = findComponent[ColorPickerPopup](root, "pop")
let pop2 = findComponent[ColorPickerPopup](root, "pop2")
var changes = 0
var lastVal = ""
pop.registerEvent(EventChange, proc(e: UIEvent) = inc changes; lastVal = e.value.toString())
check "popup default colour black", pop.currentColor.toInt() == 0
pop.click(); frames(5)
check "click opens the popup", pop.dropDownOpen
let picker = findComponent[ColorPicker](Component(screen.instance().rootComponents[^1]), "picker")
check "popup hosts a colour picker", picker != nil
let (px, py) = picker.screenXY()
check "popup stays on screen", px >= 0 and py >= 0 and px + picker.width() <= 420 and py + picker.height() <= 480, $px & "," & $py
# live tracking: picking a colour updates the swatch and fires Change
let gx = px + 100; let gy = py + 40
clickAt(gx, gy); frames(4)
check "live tracking fires Change", changes >= 1, $changes
check "Change value is a hex colour", lastVal.startsWith("#") and lastVal.len == 7, lastVal
check "currentColor changed", pop.currentColor.toInt() != 0
let sw = findComponent[Component](pop, "selectedColorPreview")
check "swatch background follows colour", sw.customStyle.backgroundColor == some(pop.currentColor.toInt()), $sw.customStyle.backgroundColor
let live = findComponent[Component](Component(screen.instance().rootComponents[^1]), "cancelApplyButtons")
check "live tracking hides Cancel/Apply", live.hidden
# clicking outside closes
clickAt(400, 470); frames(4)
check "click outside closes popup", not pop.dropDownOpen
# programmatic colour
pop.currentColor = color.fromString("#ff8800"); frames(3)
check "programmatic colour sets swatch", sw.customStyle.backgroundColor == some(0xff8800), $sw.customStyle.backgroundColor
# non-live: Cancel/Apply visible, Change only on Apply
var changes2 = 0
pop2.registerEvent(EventChange, proc(e: UIEvent) = inc changes2)
pop2.click(); frames(5)
let top2 = Component(screen.instance().rootComponents[^1])
let btns = findComponent[Component](top2, "cancelApplyButtons")
check "non-live shows Cancel/Apply", not btns.hidden
let pk2 = findComponent[ColorPicker](top2, "picker")
let (qx, qy) = pk2.screenXY()
let before = changes2
clickAt(qx + 100, qy + 40); frames(4)
check "no Change before Apply", changes2 == before, $changes2
let apply = findComponent[Component](top2, "applyButton")
apply.click(); frames(5)
check "Apply fires Change and closes", changes2 > before and not pop2.dropDownOpen, $changes2
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
