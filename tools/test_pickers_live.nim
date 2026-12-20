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
import ../src/nimui/components/color_picker
import ../src/nimui/components/calendar
import ../src/nimui/components/date_helpers
import ../src/nimui/components/text_field
import ../src/nimui/containers/calendar_view
import ../src/nimui/containers/side_bar
import ../src/nimui/containers/box
import ../src/nimui/components/label
import ../src/nimui/util/color except fromString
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
app.options.width = 420; app.options.height = 300
app.options.title = "nimui pickers"
var root: Component
app.init(proc() =
  root = fromString("""
<vbox style="padding:8px; spacing:8px;">
  <color-picker id="cp" width="250" height="200"/>
  <calendar id="cal"/>
  <dropdown id="dd" type="date" width="140"/>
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

# ---------------- ColorPicker
let cp = findComponent[ColorPicker](root, "cp")
var cpChanges = 0
cp.registerEvent(EventChange, proc(e: UIEvent) = inc cpChanges)
cp.currentColor = fromComponents(0, 255, 0)
frames(4)
check "set currentColor", cp.currentColor.g == 255 and cp.currentColor.r == 0, $cp.currentColor.toInt()
let hexField = findComponent[TextField](cp, "inputHex")
check "hex field shows colour", hexField.text.toUpperAscii() == "00FF00", hexField.text
let sv = findComponent[Component](cp, "saturationValueGraph")
let before = cp.currentColor
let c0 = cpChanges
clickAt(sv.screenLeft() + sv.width() * 0.25, sv.screenTop() + sv.height() * 0.5)
check "click on SV graph changes colour", cp.currentColor != before and cpChanges > c0, $cp.currentColor.toInt()
let hueG = findComponent[Component](cp, "hueGraph")
clickAt(hueG.screenLeft() + hueG.width() * 0.66, hueG.screenTop() + 5)
check "click on hue bar moves hue (blue-ish)", cp.currentColor.b > cp.currentColor.r, $cp.currentColor.toInt()
# typing a hex value
hexField.click()
frames(2)
ctrlKey('a'); typeText("ff0000")
check "typing hex applies colour", cp.currentColor.r == 255 and cp.currentColor.g == 0 and cp.currentColor.b == 0, $cp.currentColor.toInt()
# sliders page switch
let nextBtn = findComponent[Component](cp, "nextControls")
clickAt(nextBtn.screenLeft() + nextBtn.width() / 2, nextBtn.screenTop() + nextBtn.height() / 2)
let redInput = findComponent[TextField](cp, "inputRed")
frames(3)
check "RGB page shows red value", redInput.text == "255", redInput.text
app.screenImage.writeFile("/tmp/pickers_cp.png")

# ---------------- Calendar
let cal = findComponent[Calendar](root, "cal")
cal.selectedDate = Date(year: 2024, month: 2, day: 10)
frames(4)
check "calendar shows month", cal.date.month == 2 and cal.date.year == 2024
var dayBtn: Component = nil
for c in cal.childComponents:
  if c.hasClass("calendar-day") and c.text == "15": dayBtn = c
check "found day 15", dayBtn != nil
var calChanged = false
cal.registerEvent(EventChange, proc(e: UIEvent) = calChanged = true)
clickAt(dayBtn.screenLeft() + dayBtn.width() / 2, dayBtn.screenTop() + dayBtn.height() / 2)
check "clicking a day selects it", calChanged and cal.selectedDate.day == 15 and cal.selectedDate.month == 2, $cal.selectedDate.day
check "leap year February has 29 days",
  (block:
    var n = 0
    for c in cal.childComponents:
      if c.hasClass("calendar-day"): inc n
    n) == 29
cal.nextMonth(); frames(3)
check "nextMonth -> March", cal.date.month == 3
cal.previousYear(); frames(3)
check "previousYear -> 2023", cal.date.year == 2023 and cal.date.month == 3
app.screenImage.writeFile("/tmp/pickers_cal.png")

# ---------------- CalendarView
let cv = newCalendarView()
cv.selectedDate = Date(year: 2021, month: 11, day: 5)
discard root.addComponent(cv)
frames(6)
let monthLabel = findComponent[Component](cv, "current-month")
check "calendar view header", monthLabel.text == "November  2021", monthLabel.text
let nextM = findComponent[Component](cv, "next-month")
clickAt(nextM.screenLeft() + nextM.width() / 2, nextM.screenTop() + nextM.height() / 2)
check "next-month button advances header", monthLabel.text == "December  2021", monthLabel.text
discard root.removeComponent(cv)

# ---------------- date DropDown
let dd = findComponent[DropDown](root, "dd")
check "date dropdown defaults to today", dd.text == format(nowDate()), dd.text
var ddVal = ""
dd.registerEvent(EventChange, proc(e: UIEvent) = ddVal = e.value.toString())
dd.click(); frames(6)
check "date dropdown opens", dd.popupOpen
let popup = DropDownBuilder(dd.compositeBuilder).popup
let pcal = findComponent[Calendar](popup, "")
check "popup contains a calendar", pcal != nil
var day20: Component = nil
for c in pcal.childComponents:
  if c.hasClass("calendar-day") and c.text == "20": day20 = c
clickAt(day20.screenLeft() + day20.width() / 2, day20.screenTop() + day20.height() / 2)
check "picking a day closes popup and sets text", not dd.popupOpen and dd.text.endsWith("-20"), dd.text
check "date dropdown change event carries date", ddVal == dd.text, ddVal
app.screenImage.writeFile("/tmp/pickers_dd.png")

# ---------------- SideBar
for c in screen.instance().rootComponents.toSeq: discard screen.instance().removeComponent(c)
let content = newBox()
content.id = "content"
content.percentWidth = some(100.0)
content.percentHeight = some(100.0)
discard screen.instance().addComponent(content)
let sb = newSideBar()
sb.width = 120
sb.percentHeight = some(100.0)
sb.position = "left"
discard sb.addComponent(newLabel("side content"))
frames(4)
sb.show(); waitMs(450)
check "sidebar slides in at the left edge", abs(sb.left) < 1 and not sb.hidden, $sb.left
check "content shifted right by sidebar width", abs(content.left - 120) < 1, $content.left
app.screenImage.writeFile("/tmp/pickers_sb.png")
sb.hide(); waitMs(450)
check "sidebar hides", sb.hidden
check "content restored after hide", abs(content.left) < 1 and content.percentWidth.isSome, $content.left
sb.method = "squash"
sb.show(); waitMs(450)
check "squash narrows content", abs(content.width() - (screen.instance().width - 120)) < 2 and abs(content.left - 120) < 1, $content.width()
sb.hide(); waitMs(450)
check "squash restored", abs(content.width() - screen.instance().width) < 1, $content.width()
sb.method = "shift"; sb.position = "right"
sb.show(); waitMs(450)
check "right sidebar docks to the right edge", abs(sb.left - (screen.instance().width - 120)) < 1, $sb.left
sb.hide(); waitMs(450)
sb.position = "left"; sb.modal = true
sb.show(); waitMs(450)
check "modal sidebar has overlay", sb.overlay != nil and not sb.overlay.hidden
clickAt(350, 150)
waitMs(450)
check "overlay click closes sidebar", sb.hidden and (sb.overlay.isNil or sb.overlay.hidden)
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
