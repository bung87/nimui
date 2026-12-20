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
import ../src/nimui/components/pickers/list_item_picker
import ../src/nimui/containers/list_view
import ../src/nimui/core/item_renderer as irMod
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
import ../src/nimui/core/item_renderer as irMod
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
  <listitempicker id="lp" width="200"><data><item text="Apple"/><item text="Banana"/><item text="Cherry"/><item text="Date"/></data></listitempicker>
  <spacer height="330"/>
  <listitempicker id="lp2" width="200"><data><item text="Red"/><item text="Green"/></data></listitempicker>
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
let lp = findComponent[ListItemPicker](root, "lp")
let lp2 = findComponent[ListItemPicker](root, "lp2")
var changes = 0
lp.registerEvent(EventChange, proc(e: UIEvent) = inc changes)
check "initial selection is first item", lp.selectedIndex == 0 and lp.listView.selectedItem.toString() == "Apple"
check "panel initially closed", not lp.isPanelOpen
let (lx, ly) = lp.screenXY()
clickAt(lx + 30, ly + 10); frames(6)
check "mouse down opens the panel", lp.isPanelOpen
let pc = Component(lp.listView.parentComponent)
check "panel container on screen root", onScreen(pc)
let (px, py) = pc.screenXY()
check "panel opens below the picker", py >= ly + lp.height() - 1, $py & " vs " & $(ly + lp.height())
check "panel left aligned to picker", abs(px - lx) < 2, $px & " vs " & $lx
check "panel as wide as picker", abs(pc.width() - lp.width()) < 3, $pc.width() & " vs " & $lp.width()
check "panel on screen", py + pc.height() <= 480 and px + pc.width() <= 420
check "panel has class position-down", pc.hasClass("position-down")
check "picker gets selected class", lp.hasClass("selected")
check "opening does not fire Change", changes == 0, $changes
# select Cherry: items are ~ListView rows
let rows = lp.listView.dataSource.size
check "list shows 4 items", rows == 4, $rows
let (vx, vy) = lp.listView.screenXY()
let itemH = lp.listView.height() / 4.0
clickAt(vx + 40, vy + itemH * 2.5); frames(6)
check "selecting fires Change once", changes == 1, $changes
check "selectedIndex = 2", lp.selectedIndex == 2, $lp.selectedIndex
check "selectedItem = Cherry", lp.selectedItem.toString() == "Cherry"
check "panel closes after selection", not lp.isPanelOpen
check "panel container removed", not onScreen(pc)
check "selected class removed", not lp.hasClass("selected")
# renderer shows new item
let r = lp.findComponent[:ItemRenderer]()
check "renderer data updated", r != nil and r.data.toString() == "Cherry"
# reopen, click outside closes without Change
clickAt(lx + 30, ly + 10); frames(6)
check "reopens", lp.isPanelOpen
clickAt(410, 470); frames(6)
check "click outside closes", not lp.isPanelOpen
check "outside click no Change", changes == 1, $changes
# trigger toggles
clickAt(lx + 30, ly + 10); frames(5)
clickAt(lx + 30, ly + 10); frames(5)
check "trigger click toggles closed", not lp.isPanelOpen
# near the bottom: opens upward
let (bx, by) = lp2.screenXY()
clickAt(bx + 30, by + 10); frames(6)
check "second picker opens", lp2.isPanelOpen
let pc2 = Component(lp2.listView.parentComponent)
let (_, py2) = pc2.screenXY()
echo "lp2 at ", by, " panel at ", py2, " h=", pc2.height()
check "panel fully on screen", py2 >= 0 and py2 + pc2.height() <= 480
clickAt(410, 470); frames(5)
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
