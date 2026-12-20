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
import ../src/nimui/containers/list_view
import ../src/nimui/util/variant
import ../src/nimui/events/ui_event
import ../src/nimui/data/data_source
import ../src/nimui/backend/app_impl
import ../src/nimui/backend/input_impl
import ../src/nimui/backend/component_impl
import ../src/nimui/events/ui_event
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
app.options.width = 360; app.options.height = 360
app.options.title = "nimui dropdown"
var root: Component
app.init(proc() =
  root = fromString("""
<vbox style="padding: 10px; spacing: 8px;">
  <dropdown id="d1" width="150"><data><item text="Apple"/><item text="Banana"/><item text="Cherry"/></data></dropdown>
  <dropdown id="d2" width="150" text="Pick one"><data><item text="Red"/><item text="Green"/></data></dropdown>
  <label id="below" text="below"/>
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
frames(8)
let d1 = findComponent[DropDown](root, "d1")
let d2 = findComponent[DropDown](root, "d2")
check "d1 defaults to first item", d1.text == "Apple" and d1.selectedIndex == 0, d1.text & " idx=" & $d1.selectedIndex
check "d2 keeps explicit text", d2.text == "Pick one", d2.text
var changes = 0
var lastVal = ""
d1.registerEvent(EventChange, proc(e: UIEvent) = inc changes; lastVal = e.value.toString())
d1.click()
check "click opens popup", d1.popupOpen
frames(4)
let lv = findComponent[ListView](screen.instance(), "")
app.screenImage.writeFile("/tmp/dd_open.png")
let popup = DropDownBuilder(d1.compositeBuilder).popup
check "popup added to screen", not popup.isNil and popup.hasClass("dropdown-popup")
let list = findComponent[ListView](popup, "")
check "list has 3 items", list.dataSource.size() == 3
# click the 'Banana' row
var rows: seq[Component]
for c in findComponents[Component](list, "", 6):
  if c.hasClass("itemrenderer"): rows.add c
check "found item renderers", rows.len >= 3, $rows.len
let (bx, by) = rows[1].center()
clickAt(bx, by)
check "selecting item closes popup", not d1.popupOpen
check "text updated to Banana", d1.text == "Banana", d1.text
check "selectedIndex 1", d1.selectedIndex == 1, $d1.selectedIndex
check "change event fired with value", changes >= 1 and lastVal == "Banana", $changes & " " & lastVal
# open again, click outside closes
d1.click(); frames(3)
check "reopens", d1.popupOpen
let lbl = findComponent[Component](root, "below")
let (lx, ly) = (300.0, 330.0)
clickAt(lx, ly)
check "outside click closes", not d1.popupOpen
# programmatic
d1.selectedIndex = 2
frames(3)
check "programmatic index -> Cherry", d1.text == "Cherry" and d1.selectedIndex == 2, d1.text
d2.click(); frames(3)
let list2 = findComponent[ListView](DropDownBuilder(d2.compositeBuilder).popup, "")
check "d2 popup opens on its own list", d2.popupOpen and list2.dataSource.size() == 2
clickAt(300, 330)
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
