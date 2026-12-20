import std/tables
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
import ../src/nimui/components/slider
import ../src/nimui/components/number_stepper
import ../src/nimui/locale/formats
import ../src/nimui/locale/locale_manager as lm
import ../src/nimui/events/drag_event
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
app.options.width = 360; app.options.height = 220
var root: Component
app.init(proc() =
  root = fromString("<vbox style=\"padding:10px;spacing:10px\">" &
   "<number-stepper id=\"a\" pos=\"5\" min=\"0\" max=\"10\" step=\"1\"/>" &
   "<number-stepper id=\"p\" pos=\"1.5\" min=\"0\" max=\"10\" step=\"0.5\" precision=\"2\"/>" &
   "<number-stepper id=\"l\" pos=\"1.5\" min=\"0\" max=\"10\" step=\"0.5\" precision=\"2\"/>" &
   "<number-stepper id=\"c\" pos=\"5\" min=\"0\" max=\"10\" autoCorrect=\"true\" autoCorrectInterval=\"900\"/>" &
   "<number-stepper id=\"f\" pos=\"0\" min=\"0\" max=\"100\" step=\"5\" forceStep=\"true\" autoCorrect=\"true\" autoCorrectInterval=\"900\"/></vbox>")
  discard screen.instance().addComponent(root))
proc frames(n: int) =
  for _ in 0 ..< n: app.frame(); delay(25)
proc key(code: uint32, sc: int, md: uint32 = 0) =
  injectKey(true, code, sc, md); frames(2)
  injectKey(false, code, sc, md); frames(2)
proc typeText(t: string) = injectText(t); frames(3)
proc backspace(n = 1) =
  for _ in 0 ..< n: key(8, 42)
var failures = 0
proc check(name: string, ok: bool, info = "") =
  echo (if ok: "PASS  " else: "FAIL  "), name, (if info.len > 0: "  (" & info & ")" else: "")
  if not ok: inc failures
proc N(id: string): NumberStepper = NumberStepper(findComponent[Component](root, id))
proc field(n: NumberStepper): TextField = findComponent[TextField](n, "value")
proc clickC(c: Component) =
  let (x, y) = (c.screenXY()[0] + c.width() / 2, c.screenXY()[1] + c.height() / 2)
  injectMotion(x, y); frames(2)
  injectButton(true, x, y); frames(2)
  injectButton(false, x, y); frames(4)
proc clearField(n: NumberStepper) =
  clickC(n.field)
  key(0x4000004D'u32, 77)        # END
  for _ in 0 ..< n.field.text.len: key(8, 42)
frames(20)

check "initial text", N("a").field.text == "5", N("a").field.text
check "precision pads decimals: 1.50", N("p").field.text == "1.50", N("p").field.text
let inc = findComponent[Component](N("a"), "inc")
let deinc = findComponent[Component](N("a"), "deinc")
clickC(inc)
check "inc button steps up", N("a").pos == 6.0 and N("a").field.text == "6", $N("a").pos
clickC(deinc); clickC(deinc)
check "deinc steps down", N("a").pos == 4.0, $N("a").pos
var changes = 0
N("a").registerEvent(EventChange, proc(e: UIEvent) = inc changes)
clickC(inc)
check "Change fires once per step", changes == 1, $changes
N("a").pos = 99.0; frames(4)
check "pos clamps to max", N("a").pos == 10.0 and N("a").field.text == "10", $N("a").pos
N("a").pos = -3.0; frames(4)
check "pos clamps to min", N("a").pos == 0.0, $N("a").pos
clickC(deinc)
check "deinc at min stays at min", N("a").pos == 0.0

# --- decimal separator
N("p").decimalSeparator = ","; frames(4)
clickC(findComponent[Component](N("p"), "inc"))
check "step 0.5 with comma separator", N("p").pos == 2.0 and N("p").field.text == "2,00", $N("p").pos & " " & N("p").field.text
N("p").clearField()
typeText("3,25"); frames(4)
check "typed '3,25' parses with the separator", abs(N("p").pos - 3.25) < 0.001, $N("p").pos
# --- locale change refreshes the text
formats.`decimalSeparator=`(",")
var l = initTable[string, string]()
lm.instance().addStrings("xx", l)
lm.instance().language = "xx"; frames(6)
check "LOCALE_CHANGED re-formats with the new Formats separator", N("l").field.text == "1,50", N("l").field.text
formats.`decimalSeparator=`(".")
lm.instance().language = "en"; frames(4)
# --- keyboard / wheel
N("a").pos = 5.0; frames(3)
N("a").focus = true; frames(3)
key(0x40000052'u32, 82)    # UP
check "UP key increments", N("a").pos == 6.0, $N("a").pos
key(0x40000051'u32, 81)    # DOWN
check "DOWN key decrements", N("a").pos == 5.0, $N("a").pos
let (wx, wy) = (N("a").screenXY()[0] + 20, N("a").screenXY()[1] + 10)
injectMotion(wx, wy); frames(2)
var we: sdl3.Event
we.wheel.`type` = EVENT_MOUSE_WHEEL; we.wheel.y = 1.0; we.wheel.mouse_x = wx; we.wheel.mouse_y = wy
discard pushEvent(we); frames(4)
check "mouse wheel up increments", N("a").pos == 6.0, $N("a").pos
# --- autoCorrect
let c = N("c")
c.clearField()
typeText("999"); 
check "autoCorrect: out-of-range text is not corrected immediately", c.field.text.len > 0 and c.pos != 10.0 or c.field.text == "999", c.field.text & " pos=" & $c.pos
frames(50)      # > 900ms interval
check "autoCorrect: after the interval the value is clamped", c.pos == 10.0 and c.field.text == "10", c.field.text & " pos=" & $c.pos
# --- forceStep
let f = N("f")
f.clearField()
typeText("23"); frames(50)
check "forceStep rounds typed value to the step", f.pos == 25.0 and f.field.text == "25", $f.pos & " " & f.field.text
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
