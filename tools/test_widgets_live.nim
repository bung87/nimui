import std/[strutils, options]
import pixie
import ../src/nimui/sdl3
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/runtime_component_builder
import ../src/nimui/components/slider
import ../src/nimui/components/check_box
import ../src/nimui/containers/list_view
import ../src/nimui/containers/scroll_view
import ../src/nimui/components/vertical_scroll
import ../src/nimui/backend/app_impl
import ../src/nimui/backend/input_impl
import ../src/nimui/backend/component_impl

proc injectMotion(x, y: float) =
  var e: sdl3.Event
  e.motion.`type` = EVENT_MOUSE_MOTION; e.motion.x = x; e.motion.y = y
  discard pushEvent(e)
proc injectButton(down: bool, x, y: float) =
  var e: sdl3.Event
  e.button.`type` = if down: EVENT_MOUSE_BUTTON_DOWN else: EVENT_MOUSE_BUTTON_UP
  e.button.button = 1; e.button.down = down; e.button.x = x; e.button.y = y
  discard pushEvent(e)
proc injectWheel(dy, x, y: float) =
  var e: sdl3.Event
  e.wheel.`type` = EVENT_MOUSE_WHEEL; e.wheel.y = dy; e.wheel.mouse_x = x; e.wheel.mouse_y = y
  discard pushEvent(e)

let app = newAppImpl()
app.options.width = 420; app.options.height = 460
app.options.title = "nimui widgets"
var root: Component
app.init(proc() =
  root = fromString("""
<vbox style="padding: 10px; spacing: 8px;">
  <checkbox id="cb" text="Check"/>
  <hbox style="spacing: 10px"><optionbox id="o1" text="A" componentGroup="g" selected="true"/><optionbox id="o2" text="B" componentGroup="g"/></hbox>
  <hslider id="sl" width="200" min="0" max="100" pos="0"/>
  <listview id="lv" width="160" height="90"><data>
    <item text="One"/><item text="Two"/><item text="Three"/><item text="Four"/><item text="Five"/><item text="Six"/><item text="Seven"/><item text="Eight"/>
  </data></listview>
  <scrollview id="sv" width="160" height="60"><vbox>
    <label text="line 1"/><label text="line 2"/><label text="line 3"/><label text="line 4"/><label text="line 5"/>
    <label text="line 6"/><label text="line 7"/><label text="line 8"/><label text="line 9"/><label text="line 10"/>
  </vbox></scrollview>
</vbox>""")
  discard screen.instance().addComponent(root))

proc frames(n: int) =
  for _ in 0 ..< n: app.frame(); delay(8)
proc center(c: Component): (float, float) =
  let (x, y) = c.screenXY()
  (x + c.width() / 2, y + c.height() / 2)
proc click(c: Component, dx = 0.0, dy = 0.0) =
  let (x, y) = c.center()
  injectMotion(x + dx, y + dy); frames(2)
  injectButton(true, x + dx, y + dy); frames(2)
  injectButton(false, x + dx, y + dy); frames(3)
var failures = 0
proc check(name: string, ok: bool, info = "") =
  echo (if ok: "PASS  " else: "FAIL  "), name, (if info.len > 0: "  (" & info & ")" else: "")
  if not ok: inc failures

proc byId(id: string): Component = findComponent[Component](root, id)
frames(6)
app.screenImage.writeFile("/tmp/w_0.png")
proc dumpTree(c: Component, d: int) =
  echo "  [tree] ", "  ".repeat(d), c.nodeName, " ", c.id, " ", c.width(), "x", c.height(), " pct=", c.percentWidth()
  for ch in c.childComponents: dumpTree(ch, d + 1)
dumpTree(byId("sl"), 0)

let cb = byId("cb")
check "checkbox starts unselected", not cb.behaviours.get("selected").toBool()
cb.click(-20)
check "checkbox click selects", cb.behaviours.get("selected").toBool()
cb.click(-20)
check "checkbox second click unselects", not cb.behaviours.get("selected").toBool()

let o1 = byId("o1"); let o2 = byId("o2")
check "option A initially selected", o1.behaviours.get("selected").toBool() and not o2.behaviours.get("selected").toBool()
o2.click(-12)
check "option B click selects B", o2.behaviours.get("selected").toBool()
check "...and deselects A (group)", not o1.behaviours.get("selected").toBool()

let sl = Slider(byId("sl"))
let (sx, sy) = sl.screenXY()
let y0 = sy + sl.height() / 2
let p0 = sl.pos
injectMotion(sx + 8, y0); frames(2)
injectButton(true, sx + 8, y0); frames(2)
echo "  [dbg] slider at ", sx, ",", sy, " size ", sl.width(), "x", sl.height(), " activeThumb nil: ", sl.activeThumb.isNil, " under pt: ", componentsAtPoint(sx + 8, y0).len
for c in componentsAtPoint(sx + 8, y0): echo "  [dbg]   ", c.nodeName, " ", c.id
injectMotion(sx + 100, y0); frames(2)
injectMotion(sx + 150, y0); frames(2)
injectButton(false, sx + 150, y0); frames(3)
check "slider drag changes position", sl.pos > p0 + 20, "pos " & $p0 & " -> " & $sl.pos
app.screenImage.writeFile("/tmp/w_1.png")

let lv = ListView(byId("lv"))
let (lx, ly) = lv.screenXY()
injectMotion(lx + 40, ly + 26 * 2 + 12); frames(2)    # third row (rows are 26px)
injectButton(true, lx + 40, ly + 26 * 2 + 12); frames(2)
injectButton(false, lx + 40, ly + 26 * 2 + 12); frames(3)
check "listview click selects 3rd item", lv.selectedIndex == 2, "selectedIndex=" & $lv.selectedIndex
app.screenImage.writeFile("/tmp/w_2.png")

let sv = byId("sv")
let vs = findComponent[VerticalScroll](sv, "", recursive = true)
let (vx, vy) = sv.center()
injectMotion(vx, vy); frames(2)
injectWheel(-3, vx, vy); frames(4)
check "scrollview wheel scrolls", not vs.isNil and vs.pos > 0, (if vs.isNil: "no vscroll" else: "pos=" & $vs.pos)
app.screenImage.writeFile("/tmp/w_3.png")
echo "failures: ", failures
app.exit()
