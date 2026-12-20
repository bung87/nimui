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
import ../src/nimui/constants/selection_mode
import ../src/nimui/backend/input_impl
import ../src/nimui/containers/table_view
import ../src/nimui/containers/list_view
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
<hbox style="spacing:10px;padding:5px">
<listview id="lv" width="150" height="200" selectionMode="one-item"><data>
 <item text="Zero"/><item text="One"/><item text="Two"/><item text="Three"/><item text="Four"/><item text="Five"/><item text="Six"/><item text="Seven"/></data></listview>
<tableview id="tv" width="220" height="200"><header><column id="c1" text="Name"/></header><data>
 <item c1="A0"/><item c1="A1"/><item c1="A2"/><item c1="A3"/><item c1="A4"/></data></tableview>
</hbox>""")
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
proc down() = key(0x40000051'u32, 81)
proc up() = key(0x40000052'u32, 82)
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
let lv = findComponent[ListView](root, "lv")
let tv = findComponent[TableView](root, "tv")
proc rowCenter(v: ListView, i: int): (float, float) =
  let cont = findComponent[Component](v, "scrollview-contents", recursive = false)
  for ch in cont.childComponents:
    if ch of ItemRenderer and ItemRenderer(ch).itemIndex == i: return ch.center()
  (-1.0, -1.0)
proc clickRow(v: ListView, i: int, ctrl = false, shift = false) =
  let (x, y) = rowCenter(v, i)
  if ctrl: input_impl.ctrlDown = true
  if shift: input_impl.shiftDown = true
  clickAt(x, y); frames(3)
  if ctrl: input_impl.ctrlDown = false
  if shift: input_impl.shiftDown = false
var changes = 0
lv.registerEvent(EventChange, proc(e: UIEvent) = inc changes)
# --- ONE_ITEM
clickRow(lv, 2)
check "one-item: click selects", lv.selectedIndices == @[2], $lv.selectedIndices
check "selectedItem", lv.selectedItem.toString() == "Two", lv.selectedItem.toString()
check "Change fired", changes >= 1, $changes
clickRow(lv, 4)
check "one-item: second click replaces", lv.selectedIndices == @[4], $lv.selectedIndices
clickRow(lv, 4, ctrl = true)
check "one-item ignores ctrl toggling (still one)", lv.selectedIndices.len == 1
# --- DISABLED
lv.selectionMode = SelectionMode.Disabled
check "disabled clears selection", lv.selectedIndices.len == 0, $lv.selectedIndices
clickRow(lv, 1)
check "disabled: click does nothing", lv.selectedIndices.len == 0
# --- MULTIPLE (click selects, ctrl toggles, shift ranges)
lv.selectionMode = SelectionMode.Multiple
clickRow(lv, 1)
check "multiple: plain click selects one", lv.selectedIndices == @[1], $lv.selectedIndices
clickRow(lv, 3, ctrl = true)
check "multiple: ctrl adds", lv.selectedIndices == @[1, 3], $lv.selectedIndices
clickRow(lv, 3, ctrl = true)
check "multiple: ctrl toggles off", lv.selectedIndices == @[1], $lv.selectedIndices
clickRow(lv, 4, shift = true)
check "multiple: shift selects range 1..4", lv.selectedIndices == @[1, 2, 3, 4], $lv.selectedIndices
check "selectedItems", lv.selectedItems.len == 4 and lv.selectedItems[0].toString() == "One"
clickRow(lv, 6)
check "multiple: plain click resets to one", lv.selectedIndices == @[6], $lv.selectedIndices
# --- MULTIPLE_MODIFIER_KEY: plain click does nothing
lv.selectionMode = SelectionMode.MultipleModifierKey
lv.selectedIndices = @[]
clickRow(lv, 2)
check "modifier-key: plain click ignored", lv.selectedIndices.len == 0, $lv.selectedIndices
clickRow(lv, 2, ctrl = true)
check "modifier-key: ctrl click selects", lv.selectedIndices == @[2], $lv.selectedIndices
# --- ONE_ITEM_REPEATED fires Change on re-click
lv.selectionMode = SelectionMode.OneItemRepeated
lv.selectedIndices = @[]
clickRow(lv, 3)
let c0 = changes
clickRow(lv, 3)
check "one-item-repeated selects", lv.selectedIndices == @[3], $lv.selectedIndices
# --- programmatic
lv.selectionMode = SelectionMode.OneItem
lv.selectedItem = toVariant("Five")
frames(2)
check "selectedItem= by value", lv.selectedIndex == 5, $lv.selectedIndex
lv.selectedItems = @[toVariant("One"), toVariant("Two")]
frames(2)
check "selectedItems= by value", lv.selectedIndices == @[1, 2], $lv.selectedIndices
lv.selectionMode = SelectionMode.OneItem
check "switching to one-item trims multi selection", lv.selectedIndices.len <= 1, $lv.selectedIndices
# --- keyboard
lv.selectedIndex = 0; frames(2)
let (kx, ky) = lv.center()
clickAt(kx, ky - 80); frames(2)   # focus the list (click on first rows)
lv.selectedIndex = 0; frames(2)
down(); frames(2)
check "key DOWN selects next", lv.selectedIndex == 1, $lv.selectedIndex
down(); frames(2)
check "key DOWN again", lv.selectedIndex == 2, $lv.selectedIndex
up(); frames(2)
check "key UP selects previous", lv.selectedIndex == 1, $lv.selectedIndex
lv.selectedIndex = 0; frames(2)
up(); frames(2)
check "key UP wraps to last", lv.selectedIndex == 7, $lv.selectedIndex
# --- long press mode
lv.selectionMode = SelectionMode.MultipleLongPress
lv.longPressSelectionTime = 300
lv.selectedIndices = @[]; frames(2)
clickRow(lv, 3)
check "long-press: short click selects nothing", lv.selectedIndices.len == 0, $lv.selectedIndices
let (lx, ly) = rowCenter(lv, 3)
injectMotion(lx, ly); injectButton(true, lx, ly)
waitMs(900); frames(2)
injectButton(false, lx, ly); frames(3)
check "long-press selects the row", lv.selectedIndices == @[3], $lv.selectedIndices
clickRow(lv, 5)
check "long-press: later click toggles", lv.selectedIndices == @[3, 5], $lv.selectedIndices
# --- TableView inherits the same logic
tv.selectionMode = SelectionMode.Multiple
clickRow(ListView(tv), 1)
clickRow(ListView(tv), 3, ctrl = true)
check "tableview: multi selection works", tv.selectedIndices == @[1, 3], $tv.selectedIndices

# --- selection scrolls the item into view (Haxe ensureVirtualItemVisible)
var items2 = ""
for i in 0 ..< 40: items2.add "<item text=\"Item " & $i & "\"/>"
let lv2c = fromString("<listview id=\"lv2\" width=\"150\" height=\"100\"><data>" & items2 & "</data></listview>")
discard root.addComponent(lv2c)
frames(8)
let lv2 = findComponent[ListView](root, "lv2")
check "lv2 starts at top", lv2.vscrollPos == 0.0
check "virtual list scroll range covers all 40 items", lv2.vscrollMax > 800.0, $lv2.vscrollMax
lv2.selectedIndex = 30; frames(6)
check "selectedIndex=30 scrolls into view", lv2.vscrollPos > 0.0, $lv2.vscrollPos
let posAt30 = lv2.vscrollPos
echo "  lv2 vscrollMax=", lv2.vscrollMax, " pageSize=", lv2.vscrollPageSize, " contentsH=", findComponent[Component](lv2, "scrollview-contents", false).height(), " kids=", findComponent[Component](lv2, "scrollview-contents", false).childComponents.len
lv2.selectedIndex = 0; frames(6)
check "selectedIndex=0 scrolls back to top", lv2.vscrollPos < posAt30 and lv2.vscrollPos == 0.0, $lv2.vscrollPos
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
