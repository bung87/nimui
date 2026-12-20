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
import ../src/nimui/containers/table_view
import ../src/nimui/containers/scroll_view
import ../src/nimui/components/horizontal_scroll
import ../src/nimui/constants/scroll_mode
import ../src/nimui/constants/scroll_policy
import ../src/nimui/events/mouse_event
import ../src/nimui/constants/mouse_button
import ../src/nimui/components/column
import ../src/nimui/components/vertical_scroll
import ../src/nimui/components/scroll
import ../src/nimui/containers/list_view
import ../src/nimui/util/variant
import ../src/nimui/events/ui_event
import ../src/nimui/data/data_source
import ../src/nimui/events/sort_event
import ../src/nimui/util/variant
import ../src/nimui/backend/app_impl
import ../src/nimui/backend/input_impl
import ../src/nimui/backend/component_impl
import ../src/nimui/events/ui_event
import ../src/nimui/data/data_source
import ../src/nimui/events/sort_event
import ../src/nimui/util/variant

var keep: seq[string]
proc injectMotion(x, y: float) =
  var e: sdl3.Event
  e.motion.`type` = EVENT_MOUSE_MOTION; e.motion.x = x; e.motion.y = y
  discard pushEvent(e)
proc injectButton(down: bool, x, y: float, btn: uint8 = 1) =
  var e: sdl3.Event
  e.button.`type` = if down: EVENT_MOUSE_BUTTON_DOWN else: EVENT_MOUSE_BUTTON_UP
  e.button.button = btn; e.button.down = down; e.button.x = x; e.button.y = y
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


proc lines(n: int, tag: string): string =
  for i in 1 .. n: result.add "<label text=\"" & tag & " line " & $i & "\"/>\n"
proc btns(n: int): string =
  for i in 1 .. n: result.add "<button id=\"b" & $i & "\" text=\"Btn " & $i & "\"/>\n"
proc sv(id, attrs, inner: string): string =
  "<scrollview id=\"" & id & "\" width=\"150\" height=\"100\" " & attrs & ">\n" & inner & "</scrollview>\n"

let app = newAppImpl()
app.options.width = 640; app.options.height = 340
app.options.title = "nimui scrollview"
var root: Component
app.init(proc() =
  root = fromString("<vbox style=\"padding:5px\">\n<hbox>\n" &
    sv("a", "", lines(10, "a")) &
    sv("b", "verticalScrollPolicy=\"never\"", lines(10, "b")) &
    sv("c", "verticalScrollPolicy=\"always\"", lines(1, "c")) &
    sv("d", "", lines(10, "d")) &
    "</hbox>\n<hbox>\n" &
    sv("e", "scrollMode=\"normal\"", lines(10, "e")) &
    sv("f", "scrollMode=\"inertial\"", lines(20, "f")) &
    sv("g", "", btns(8)) &
    sv("h", "autoHideScrolls=\"true\"", lines(10, "h")) &
    "</hbox>\n<hbox>\n" &
    sv("i", "scrollMouseButton=\"middle\"", lines(10, "i")) &
    sv("j", "scrollPolicy=\"never\"", lines(10, "j")) &
    "</hbox>\n</vbox>")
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
proc drag(x, y, dy: float, steps = 6, btn: uint8 = 1, release = true) =
  injectMotion(x, y); frames(2)
  injectButton(true, x, y, btn); frames(2)
  for i in 1 .. steps:
    injectMotion(x, y + dy * float(i) / float(steps)); frames(1)
  if release:
    injectButton(false, x, y + dy, btn); frames(3)
proc wheel(c: Component, dy: float, shiftHeld = false) =
  let (wx, wy) = c.center()
  injectMotion(wx, wy); frames(2)
  var we: sdl3.Event
  we.wheel.`type` = EVENT_MOUSE_WHEEL; we.wheel.y = dy; we.wheel.mouse_x = wx; we.wheel.mouse_y = wy
  discard pushEvent(we); frames(4)

var failures = 0
proc check(name: string, ok: bool, info = "") =
  echo (if ok: "PASS  " else: "FAIL  "), name, (if info.len > 0: "  (" & info & ")" else: "")
  if not ok: inc failures
frames(10)
proc S(id: string): ScrollView = findComponent[ScrollView](root, id)
proc vs(id: string): VerticalScroll = findComponent[VerticalScroll](S(id), "", false)
proc hs(id: string): HorizontalScroll = findComponent[HorizontalScroll](S(id), "", false)

# --- XML attributes
check "xml scrollMode=normal", S("e").scrollMode == ScrollMode.Normal
check "xml scrollMode=inertial", S("f").scrollMode == ScrollMode.Inertial
check "xml verticalScrollPolicy=never", S("b").verticalScrollPolicy == ScrollPolicy.Never
check "xml scrollPolicy=never sets both", S("j").horizontalScrollPolicy == ScrollPolicy.Never and S("j").verticalScrollPolicy == ScrollPolicy.Never
check "xml scrollMouseButton=middle", S("i").scrollMouseButton == MouseButton.Middle
check "xml autoHideScrolls", S("h").autoHideScrolls
# --- scrollbars: created / policy
check "a: vscroll created on overflow", not vs("a").isNil
check "a: no hscroll", hs("a").isNil
check "b: policy never -> no visible vscroll", vs("b").isNil or (vs("b").hidden and not vs("b").includeInLayout)
check "c: policy always -> vscroll though no overflow", not vs("c").isNil and not vs("c").hidden, (if vs("c").isNil: "nil" else: "max=" & $vs("c").max)
check "j: scrollPolicy never -> no vscroll visible", vs("j").isNil or vs("j").hidden
check "h: autoHide -> vscroll hidden+not in layout", not vs("h").isNil and vs("h").hidden and not vs("h").includeInLayout
check "isScrollable a", S("a").isScrollable and S("a").vscrollMax > 0
check "isScrollable c false", not S("c").isScrollable
# --- wheel
let a0 = vs("a").pos
wheel(S("a"), -1.0)
check "a: wheel down scrolls by 50", vs("a").pos - a0 == 50.0 or vs("a").pos == vs("a").max, $(vs("a").pos - a0)
wheel(S("a"), 1.0)
check "a: wheel up scrolls back", vs("a").pos == a0, $vs("a").pos
let b0 = S("b").vscrollPos
wheel(S("b"), -1.0)
check "b: wheel ignored with policy never", S("b").vscrollPos == b0
# --- drag modes
let d0 = vs("d").pos
let (dx, dy) = S("d").center()
drag(dx - 20, dy - 30, -40)
check "d: default mode drag scrolls content", vs("d").pos > d0 + 20, $vs("d").pos
let e0 = vs("e").pos
let (ex, ey) = S("e").center()
drag(ex - 20, ey - 30, -40)
check "e: normal mode: drag does not scroll", vs("e").pos == e0, $vs("e").pos
# --- inertial
let (fx, fy) = S("f").center()
injectMotion(fx - 20, fy - 30); frames(2)
injectButton(true, fx - 20, fy - 30); frames(1)
for i in 1 .. 4:
  injectMotion(fx - 20, fy - 30 - 12.0 * float(i)); frames(1)
let atRelease = vs("f").pos
injectButton(false, fx - 20, fy - 30 - 48); frames(2)
let justAfter = vs("f").pos
frames(30)
check "f: inertial keeps scrolling after release", vs("f").pos > justAfter + 3, $atRelease & " -> " & $justAfter & " -> " & $vs("f").pos
# --- drag over buttons pauses container clicks, then resumes
var clicks = 0
for c in findComponents[Button](S("g"), "", 6):
  c.registerEvent(EventClick, proc(e: MouseEvent) = inc clicks)
let (gx, gy) = S("g").center()
let g0 = vs("g").pos
drag(gx - 10, gy, -40)
frames(6)
check "g: dragging on buttons scrolls", vs("g").pos > g0 + 20, $vs("g").pos
check "g: drag does not click the button", clicks == 0, $clicks
var visBtn: Component
for c in findComponents[Button](S("g"), "", 6):
  let cy = c.screenXY()[1]
  if visBtn.isNil and cy > S("g").screenXY()[1] + 5 and cy + c.height() < S("g").screenXY()[1] + 95: visBtn = c
let (bx, by) = visBtn.center()
clickAt(bx, by)
check "g: normal click works again after drag", clicks == 1, $clicks
# --- middle button scroll
let i0 = vs("i").pos
let (ix, iy) = S("i").center()
drag(ix - 20, iy - 30, -40)
check "i: left drag ignored (scrollMouseButton=middle)", vs("i").pos == i0
drag(ix - 20, iy - 30, -40, btn = 2)
check "i: middle drag scrolls", vs("i").pos > i0 + 20, $vs("i").pos
# --- autoHide: wheel fades scrollbar in, then out again
wheel(S("h"), -1.0)
check "h: wheel scrolls", S("h").vscrollPos > 0
check "h: scrollbar visible during wheel", not vs("h").hidden
frames(60)
check "h: scrollbar fades out after wheel", vs("h").hidden
# --- ensureVisible
let target = findComponent[Component](S("a"), "", true)
var lastLabel: Component
for c in findComponents[Component](S("a"), "", 4):
  if c.nodeName == "label": lastLabel = c
S("a").vscrollPos = 0.0; frames(3)
S("a").ensureVisible(lastLabel); frames(3)
check "a: ensureVisible scrolls to last label", vs("a").pos > 0, $vs("a").pos
# --- policy switch at runtime destroys/creates scrollbar
# --- removing children removes scrollbar (non-virtual)
S("d").verticalScrollPolicy = ScrollPolicy.Auto
var kids: seq[Component]
for c in findComponents[Component](S("d"), "", 4):
  if c.nodeName == "label": kids.add c
for k in kids[2 .. ^1]: discard S("d").removeComponent(k)
frames(6)
check "d: scrollbar destroyed when content fits", vs("d").isNil or vs("d").hidden
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
