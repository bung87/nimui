import std/[strutils, options]
import pixie
import ../src/nimui/sdl3
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/runtime_component_builder
import ../src/nimui/components/text_field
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
app.options.title = "nimui textfield"
var root: Component
app.init(proc() =
  root = fromString("""
<vbox style="padding: 10px; spacing: 8px;">
  <textfield id="t1" width="200"/>
  <textfield id="t2" width="200" placeholder="type here"/>
  <textfield id="t3" width="200" maxChars="5" text=""/>
  <textfield id="t4" width="200" restrictChars="0-9"/>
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

proc byId(id: string): TextField = findComponent[TextField](root, id)
frames(6)
let t1 = byId("t1"); let t2 = byId("t2"); let t3 = byId("t3"); let t4 = byId("t4")
check "placeholder shown (empty class)", t2.hasClass(":empty")

t1.click()
check "click focuses t1", t1.focus
typeText("abc")
check "typing abc", t1.text == "abc", t1.text
backspace()
check "backspace", t1.text == "ab", t1.text
left(); typeText("X")
check "left + insert", t1.text == "aXb", t1.text
home(); typeText("Z")
check "home + insert", t1.text == "ZaXb", t1.text
endk(); typeText("!")
check "end + insert", t1.text == "ZaXb!", t1.text
left(); left(); del()
check "delete", t1.text == "ZaX!", t1.text
app.screenImage.writeFile("/tmp/tf_a.png")

ctrlKey('a'); typeText("Q")
check "ctrl+A then type replaces", t1.text == "Q", t1.text
typeText(" hello world")
check "append", t1.text == "Q hello world", t1.text
# selection with shift+left, copy, paste
key(16, 0, shift)    # shift alone (sets selection start)
injectKey(true, 16, 225, shift); frames(1)
left(shift); left(shift); left(shift)
injectKey(false, 16, 225, 0); frames(1)
app.screenImage.writeFile("/tmp/tf_sel.png")
ctrlKey('c')
endk(); ctrlKey('v')
check "copy/paste", t1.text.endsWith("worldrld") or t1.text.endsWith("worldrld") , t1.text
app.screenImage.writeFile("/tmp/tf_b.png")

# click to position the caret
t1.text = "0123456789"
frames(3)
let (cx, cy) = t1.center()
let (sx, sy) = t1.screenXY()
let padL = t1.style.paddingLeft.get(0.0) + t1.style.borderLeftSize.get(t1.style.borderSize.get(0.0))
clickAt(sx + padL + 1, cy)
check "click at start -> caret 0", t1.caretIndex == 0, $t1.caretIndex
clickAt(sx + 190, cy)
check "click past end -> caret at end", t1.caretIndex == 10, $t1.caretIndex

# placeholder / focus
t2.click()
check "placeholder removed on focus", not t2.hasClass(":empty")
t1.click()
echo "dbg t2 focus=", t2.focus, " empty=", t2.hasClass(":empty"), " text=[", t2.text, "] input=[", t2.getTextInput().text, "] t1focus=", t1.focus
check "placeholder back after blur", t2.hasClass(":empty") and t2.text == ""

# maxChars
t3.click(); typeText("1234567")
check "maxChars=5", t3.text == "12345", t3.text
# restrictChars
t4.click(); typeText("a1b2c3")
check "restrictChars 0-9", t4.text == "123", t4.text

# submit
var submitted = false
t4.registerEvent(EventSubmit, proc(e: UIEvent) = submitted = true)
key(13, 40)
check "Enter submits", submitted
t3.click(); ctrlKey('a'); typeText("zz")
app.screenImage.writeFile("/tmp/tf_c.png")
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
