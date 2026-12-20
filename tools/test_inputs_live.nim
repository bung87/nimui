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
import ../src/nimui/backend/app_impl
import ../src/nimui/backend/input_impl
import ../src/nimui/backend/component_impl
import ../src/nimui/events/ui_event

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
app.options.width = 360; app.options.height = 300
app.options.title = "nimui inputs"
var root: Component
app.init(proc() =
  root = fromString("""
<vbox style="padding: 10px; spacing: 8px;">
  <numberstepper id="n1" pos="5" min="0" max="10"/>
  <numberstepper id="n2" pos="1.5" step="0.5" precision="1"/>
  <textarea id="a1" width="200" height="60" text="one&#10;two&#10;three&#10;four&#10;five&#10;six&#10;seven"/>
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
frames(6)
let n1 = findComponent[NumberStepper](root, "n1")
let n2 = findComponent[NumberStepper](root, "n2")
let a1 = findComponent[TextArea](root, "a1")
check "xml pos=5", n1.pos == 5.0, $n1.pos
check "field shows 5", findComponent[TextField](n1, "value").text == "5", findComponent[TextField](n1, "value").text
check "precision text", findComponent[TextField](n2, "value").text == "1.5", findComponent[TextField](n2, "value").text
let inc = findComponent[Button](n1, "inc"); let deinc = findComponent[Button](n1, "deinc")
inc.click(); check "inc click -> 6", n1.pos == 6.0, $n1.pos
deinc.click(); deinc.click(); check "deinc x2 -> 4", n1.pos == 4.0, $n1.pos
for i in 0 ..< 8: inc.click()
check "clamped to max 10", n1.pos == 10.0, $n1.pos
findComponent[Button](n2, "inc").click()
check "step .5 -> 2.0", n2.pos == 2.0 and findComponent[TextField](n2, "value").text == "2.0", findComponent[TextField](n2, "value").text
# typing into the stepper field
let vf = findComponent[TextField](n1, "value")
vf.click()
ctrlKey('a'); typeText("7")
check "typed 7", n1.pos == 7.0, $n1.pos & " text=" & vf.text
typeText("x")
check "restrict chars rejects x", vf.text == "7", vf.text
# mouse wheel on stepper
let (wx, wy) = n1.center()
var we: sdl3.Event
we.wheel.`type` = EVENT_MOUSE_WHEEL; we.wheel.y = 1.0; we.wheel.mouse_x = wx; we.wheel.mouse_y = wy
injectMotion(wx, wy); frames(2)
discard pushEvent(we); frames(3)
check "wheel up increments", n1.pos == 8.0, $n1.pos
# textarea
a1.click()
check "textarea focus", a1.focus
typeText("!")
check "textarea typing", "!" in a1.text, a1.text
let hasV = findComponent[Component](a1, "textarea-vscroll") != nil
check "textarea has vscroll for 7 lines in 60px", hasV
ctrlKey('a'); typeText("short")
frames(4)
check "textarea replace", a1.text == "short", a1.text
check "vscroll removed when text fits", findComponent[Component](a1, "textarea-vscroll").isNil
app.screenImage.writeFile("/tmp/in_live.png")
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
