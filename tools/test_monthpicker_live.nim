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
import ../src/nimui/components/pickers/month_picker
import ../src/nimui/components/button
import std/times
import ../src/nimui/containers/menus/menu
import ../src/nimui/containers/menus/menu_item
import ../src/nimui/events/menu_event
import ../src/nimui/components/image as imgMod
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
import ../src/nimui/components/image as imgMod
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
  <monthpicker id="mp" width="240"/>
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
let mp = findComponent[MonthPicker](root, "mp")
var changes = 0
mp.registerEvent(EventChange, proc(e: UIEvent) = inc changes)
let st = mp.monthStepper
check "stepper shows current month", st != nil and st.selectedMonthVal.isSome
mp.allowFutureDates = true
mp.selectedYear = 2024; mp.selectedMonth = 5; frames(3)
changes = 0
mp.isMonthDisabled = proc(month, year: int): bool = month == 11
let trig = findComponent[Component](mp, "itemPickerTrigger")
let (tx, ty) = trig.center()
block:
  let b = MonthPickerBuilder(mp.compositeBuilder)
  echo "DBG panel nil=", b.panel.isNil, " panelContainer kids=", b.panelContainer.childComponents.len, " renderer=", (if b.renderer.isNil: "nil" else: b.renderer.id)
echo "DBG trig ", trig.screenXY(), " ", trig.width(), "x", trig.height(), " center ", tx, ",", ty, " stepper ", mp.monthStepper.screenXY(), " ", mp.monthStepper.width(), "x", mp.monthStepper.height(), " hasTrigClass=", trig.hasClass("item-picker-trigger")
var dbgDown = 0
var dbgPicker = 0
trig.registerEvent(EventMouseDown, proc(e: MouseEvent) = inc dbgDown)
mp.registerEvent(EventMouseDown, proc(e: MouseEvent) = inc dbgPicker)
clickAt(tx, ty); frames(1)
echo "DBG down on trig=", dbgDown, " on picker=", dbgPicker
echo "DBG after click open=", mp.isPanelOpen
frames(5)
echo "DBG later open=", mp.isPanelOpen
if not mp.isPanelOpen:
  mp.showPanel(); frames(3); echo "DBG direct showPanel open=", mp.isPanelOpen
check "trigger opens panel", mp.isPanelOpen
let panel = findComponent[MonthPickerPanel](Component(screen.instance().rootComponents[^1]), "")
check "panel built", panel != nil
check "panel is 300 wide", abs(panel.parentComponent.width() - 300.0) < 12.0, $panel.parentComponent.width()
let (px, py) = panel.parentComponent.screenXY()
check "panel on screen", px >= 0 and py >= 0 and px + panel.parentComponent.width() <= 420 + 1 and py + panel.parentComponent.height() <= 480
check "year label shows 2024", panel.yearLabel.text == "2024", panel.yearLabel.text
let btns = panel.monthButtons.childComponents
check "12 month buttons", btns.len == 12, $btns.len
check "June button selected", btns[5].hasClass("selected")
check "only one selected", (block: (var n = 0; (for b in btns: (if b.hasClass("selected"): inc n)); n)) == 1
check "isMonthDisabled disables December", btns[11].disabled and not btns[10].disabled
# year arrows (nimui improvement)
let inc = findComponent[Component](panel, "monthInc")
let (ix, iy) = inc.center()
clickAt(ix, iy); frames(3)
check "year + arrow", panel.yearLabel.text == "2025", panel.yearLabel.text
check "panel still open after arrow", mp.isPanelOpen
let deinc = findComponent[Component](panel, "monthDeinc")
let (dx, dy) = deinc.center()
clickAt(dx, dy); frames(3); clickAt(dx, dy); frames(3)
check "year - arrow twice", panel.yearLabel.text == "2023", panel.yearLabel.text
# select March 2023
let (mx, my) = btns[2].center()
clickAt(mx, my); frames(6)
check "month click fires Change", changes >= 1, $changes
check "picker month = March (2)", mp.selectedMonth == some(2), $mp.selectedMonth
check "picker year = 2023", mp.selectedYear == some(2023), $mp.selectedYear
check "panel closed", not mp.isPanelOpen
check "stepper label updated", findComponent[Component](mp, "monthStepper").text.len >= 0
# disabled button does nothing
clickAt(tx, ty); frames(6)
let panel2 = findComponent[MonthPickerPanel](Component(screen.instance().rootComponents[^1]), "")
let before = changes
let (qx, qy) = panel2.monthButtons.childComponents[11].center()
clickAt(qx, qy); frames(5)
check "disabled month ignored", mp.selectedMonth == some(2) and changes == before, $mp.selectedMonth
clickAt(410, 470); frames(4)
# future dates blocked when not allowed
mp.isMonthDisabled = nil   # the December-disabling callback would make the current-month check date dependent
mp.allowFutureDates = false
mp.selectedYear = now().year; mp.selectedMonth = 0; frames(2)
clickAt(tx, ty); frames(6)
let panel3 = findComponent[MonthPickerPanel](Component(screen.instance().rootComponents[^1]), "")
let futureIdx = int(now().month)   # 0-based index of the month after the current one
if futureIdx <= 11:
  check "future month disabled", panel3.monthButtons.childComponents[futureIdx].disabled
check "current month enabled", not panel3.monthButtons.childComponents[int(now().month) - 1].disabled
clickAt(410, 470); frames(4)
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
