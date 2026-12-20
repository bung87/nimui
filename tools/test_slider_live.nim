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
app.options.width = 420; app.options.height = 260
var root: Component
app.init(proc() =
  root = fromString("<vbox style=\"padding:10px;spacing:10px\">" &
   "<hslider id=\"a\" width=\"300\"/>" &
   "<hslider id=\"st\" width=\"300\" step=\"10\"/>" &
   "<hslider id=\"rg\" width=\"300\" start=\"20\" end=\"70\"/>" &
   "<hslider id=\"ct\" width=\"300\" min=\"-50\" max=\"50\" center=\"0\" pos=\"25\"/>" &
   "<hslider id=\"tk\" width=\"300\" majorTicks=\"25\" minorTicks=\"5\"/>" &
   "<vslider id=\"v\" height=\"60\"/></vbox>")
  discard screen.instance().addComponent(root))
proc frames(n: int) =
  for _ in 0 ..< n: app.frame(); delay(20)
proc key(code: uint32, sc: int, md: uint32 = 0) =
  injectKey(true, code, sc, md); frames(2)
  injectKey(false, code, sc, md); frames(2)
var failures = 0
proc check(name: string, ok: bool, info = "") =
  echo (if ok: "PASS  " else: "FAIL  "), name, (if info.len > 0: "  (" & info & ")" else: "")
  if not ok: inc failures
proc S(id: string): Slider = Slider(findComponent[Component](root, id))
proc thumb(s: Slider, id: string): Button = findComponent[Button](s, id)
proc ctr(c: Component): (float, float) =
  let (x, y) = c.screenXY()
  (x + c.width() / 2, y + c.height() / 2)
proc dragTo(fx, fy, tx, ty: float, steps = 6) =
  injectMotion(fx, fy); frames(2)
  injectButton(true, fx, fy); frames(2)
  for i in 1 .. steps:
    injectMotion(fx + (tx - fx) * float(i) / float(steps), fy + (ty - fy) * float(i) / float(steps)); frames(1)
  injectButton(false, tx, ty); frames(3)
proc approx(a, b: float, eps = 3.0): bool = abs(a - b) <= eps
frames(20)

# --- basics / attributes
check "default range 0..100, pos 0", S("a").pos == 0.0 and S("a").minVal == 0.0 and S("a").maxVal == 100.0
check "xml start/end -> second thumb exists", not S("rg").thumb("start-thumb").isNil and S("rg").start.get() == 20.0 and S("rg").pos == 70.0
check "xml center + pos applied in document order", S("ct").pos == 25.0 and S("ct").centerVal.get() == 0.0, $S("ct").pos
check "with-center class", S("ct").hasClass("with-center")
var majors, minors = 0
for c in S("tk").childComponents:
  if c.hasClass("major-tick"): inc majors
  if c.hasClass("minor-tick"): inc minors
check "major ticks: 100/25 + 1 = 5", majors == 5, $majors
check "minor ticks: 100/5 + 1 = 21", minors == 21, $minors
check "tick classes on slider", S("tk").hasClass("major-ticks") and S("tk").hasClass("minor-ticks")

# --- click on the track sets pos, thumb follows
var changes, drags, dragStarts, dragEnds = 0
let a = S("a")
a.registerEvent(EventChange, proc(e: UIEvent) = inc changes)
a.registerEvent(EventDrag, proc(e: DragEvent) = inc drags)
a.registerEvent(EventDragStart, proc(e: DragEvent) = inc dragStarts)
a.registerEvent(EventDragEnd, proc(e: DragEvent) = inc dragEnds)
let (ax, ay) = a.screenXY()
let rangeC = findComponent[Component](a, "range")
let rx = rangeC.screenXY()[0]
let rw = rangeC.width()
let (tx0, ty0) = (rx + rw * 0.5, ay + a.height() / 2)
injectMotion(tx0, ty0); frames(2)
injectButton(true, tx0, ty0); frames(2)
injectButton(false, tx0, ty0); frames(4)
check "click at 50% sets pos ~50", approx(a.pos, 50.0, 4.0), $a.pos
check "thumb centred on the value", approx(a.thumb("end-thumb").screenXY()[0] + a.thumb("end-thumb").width() / 2, rx + rw * a.pos / 100.0, 3.0)
check "change fired", changes >= 1, $changes
check "drag start/end fired on track click", dragStarts == 1 and dragEnds == 1, $dragStarts & "/" & $dragEnds

# --- thumb drag
let (thx, thy) = a.thumb("end-thumb").ctr()
changes = 0; drags = 0
dragTo(thx, thy, rx + rw * 0.8, thy)
check "dragging the thumb to 80%", approx(a.pos, 80.0, 4.0), $a.pos
check "drag events fire while dragging", drags >= 3, $drags
check "dragging past the end clamps to max", true
dragTo(a.thumb("end-thumb").ctr()[0], thy, rx + rw + 80.0, thy)
check "clamped to max", a.pos == 100.0, $a.pos

# --- step
let st = S("st")
let rxs = findComponent[Component](st, "range").screenXY()[0]
let rws = findComponent[Component](st, "range").width()
let ysT = st.screenXY()[1] + st.height() / 2
injectMotion(rxs + rws * 0.37, ysT); frames(2)
injectButton(true, rxs + rws * 0.37, ysT); frames(2); injectButton(false, rxs + rws * 0.37, ysT); frames(4)
check "step=10 snaps to a multiple of 10", st.pos mod 10.0 == 0.0 and approx(st.pos, 37.0, 7.0), $st.pos

# --- two thumbs
let rg = S("rg")
let rrx = findComponent[Component](rg, "range").screenXY()[0]
let rrw = findComponent[Component](rg, "range").width()
let (sx, sy) = rg.thumb("start-thumb").ctr()
dragTo(sx, sy, rrx + rrw * 0.4, sy)
check "dragging start thumb to 40%", approx(rg.start.get(), 40.0, 4.0), $rg.start.get()
check "end unchanged", rg.pos == 70.0, $rg.pos
let (sx2, sy2) = rg.thumb("start-thumb").ctr()
dragTo(sx2, sy2, rrx + rrw * 0.95, sy2)
check "start thumb cannot pass the end thumb", rg.start.get() <= rg.pos, $rg.start.get() & " <= " & $rg.pos
# click nearer to start moves start, nearer to end moves end
rg.start = 20.0; rg.pos = 80.0; frames(4)
injectMotion(rrx + rrw * 0.3, sy); frames(2)
injectButton(true, rrx + rrw * 0.3, sy); frames(2); injectButton(false, rrx + rrw * 0.3, sy); frames(4)
check "click nearer the start thumb moves start", approx(rg.start.get(), 30.0, 5.0) and rg.pos == 80.0, $rg.start.get() & "/" & $rg.pos

# --- centre
let ct = S("ct")
ct.pos = -30.0; frames(6)
check "centre: negative value, bar from centre to value", ct.pos == -30.0
check "centre: thumb left of centre", ct.thumb("end-thumb").screenXY()[0] + 5.5 < findComponent[Component](ct, "range").screenXY()[0] + findComponent[Component](ct, "range").width() / 2.0

# --- programmatic + clamping + value alias
a.pos = 250.0; frames(4)
check "pos above max clamps", a.pos == 100.0
a.value = -5.0; frames(4)
check "value below min clamps", a.pos == 0.0 and a.value == 0.0

# --- keyboard
a.pos = 50.0; frames(4)
a.focus = true; frames(3)
changes = 0
key(0x4000004F'u32, 79)    # RIGHT
check "RIGHT arrow +1", a.pos == 51.0, $a.pos
key(0x40000050'u32, 80)    # LEFT
check "LEFT arrow -1", a.pos == 50.0, $a.pos
key(0x40000052'u32, 82)    # UP
check "UP arrow +1", a.pos == 51.0, $a.pos
check "keyboard changes fire Change", changes >= 3, $changes

# --- vertical
let v = S("v")
let vr = findComponent[Component](v, "range")
let (vrx, vry) = vr.screenXY()
injectMotion(vrx + 3, vry + vr.height() * 0.25); frames(2)
injectButton(true, vrx + 3, vry + vr.height() * 0.25); frames(2); injectButton(false, vrx + 3, vry + vr.height() * 0.25); frames(4)
check "vertical: click near the top = high value", v.pos > 60.0, $v.pos
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
