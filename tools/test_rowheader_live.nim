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

import ../src/nimui/events/item_event
import ../src/nimui/containers/row_header
import ../src/nimui/containers/hbox
import ../src/nimui/containers/scroll_view
import ../src/nimui/core/item_renderer
import ../src/nimui/components/check_box
import ../src/nimui/components/label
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
app.options.title = "nimui row header"
var root: Component
app.init(proc() =
  root = fromString("""<hbox id="h" style="padding:10px;" width="100%" height="100%">
<tableview id="grid" width="300" height="170">
  <header>
    <column id="a" text="A" width="150"/>
    <column id="b" text="B" width="150"/>
    <column id="c" text="C" width="150"/>
    <column id="d" text="D" width="150"/>
  </header>
  <data>
    <item a="r0" b="b0" c="c0" d="d0"/>
    <item a="r1" b="b1" c="c1" d="d1"/>
    <item a="r2" b="b2" c="c2" d="d2"/>
    <item a="r3" b="b3" c="c3" d="d3"/>
    <item a="r4" b="b4" c="c4" d="d4"/>
    <item a="r5" b="b5" c="c5" d="d5"/>
    <item a="r6" b="b6" c="c6" d="d6"/>
    <item a="r7" b="b7" c="c7" d="d7"/>
    <item a="r8" b="b8" c="c8" d="d8"/>
    <item a="r9" b="b9" c="c9" d="d9"/>
    <item a="r10" b="b10" c="c10" d="d10"/>
    <item a="r11" b="b11" c="c11" d="d11"/>
    <item a="r12" b="b12" c="c12" d="d12"/>
    <item a="r13" b="b13" c="c13" d="d13"/>
    <item a="r14" b="b14" c="c14" d="d14"/>
    <item a="r15" b="b15" c="c15" d="d15"/>
    <item a="r16" b="b16" c="c16" d="d16"/>
    <item a="r17" b="b17" c="c17" d="d17"/>
    <item a="r18" b="b18" c="c18" d="d18"/>
    <item a="r19" b="b19" c="c19" d="d19"/>
    <item a="r20" b="b20" c="c20" d="d20"/>
    <item a="r21" b="b21" c="c21" d="d21"/>
    <item a="r22" b="b22" c="c22" d="d22"/>
    <item a="r23" b="b23" c="c23" d="d23"/>
    <item a="r24" b="b24" c="c24" d="d24"/>
    <item a="r25" b="b25" c="c25" d="d25"/>
    <item a="r26" b="b26" c="c26" d="d26"/>
    <item a="r27" b="b27" c="c27" d="d27"/>
    <item a="r28" b="b28" c="c28" d="d28"/>
    <item a="r29" b="b29" c="c29" d="d29"/>
    <item a="r30" b="b30" c="c30" d="d30"/>
    <item a="r31" b="b31" c="c31" d="d31"/>
    <item a="r32" b="b32" c="c32" d="d32"/>
    <item a="r33" b="b33" c="c33" d="d33"/>
    <item a="r34" b="b34" c="c34" d="d34"/>
    <item a="r35" b="b35" c="c35" d="d35"/>
    <item a="r36" b="b36" c="c36" d="d36"/>
    <item a="r37" b="b37" c="c37" d="d37"/>
    <item a="r38" b="b38" c="c38" d="d38"/>
    <item a="r39" b="b39" c="c39" d="d39"/>
  </data>
</tableview>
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
frames(8)
let tv = findComponent[TableView](root, "")
let hb = root
let rh = newRowHeader(tv, 40.0)
discard hb.addComponentAt(rh, 0)
frames(40)
proc headerRows(): seq[ItemRenderer] =
  for c in findComponents[ItemRenderer](rh, "", 8): result.add c
proc tableRows(): seq[CompoundItemRenderer] =
  for c in findComponents[CompoundItemRenderer](tv, "", 8): result.add c
proc labelText(r: ItemRenderer): string =
  let l = findComponent[Label](r, "text")
  if l.isNil: "" else: l.text
let hr = headerRows()
check "row header built label rows", hr.len >= 4, $hr.len
check "first label is 1", hr.len > 0 and labelText(hr[0]) == "1", (if hr.len > 0: labelText(hr[0]) else: "")
proc alignment(): (int, float) =
  ## (matched pairs, worst |y difference|) between header labels and table rows with the same index
  var worst = 0.0
  var n = 0
  let tr = tableRows()
  for h in headerRows():
    for t in tr:
      if t.itemIndex == h.itemIndex:
        inc n
        worst = max(worst, abs(h.screenXY()[1] - t.screenXY()[1]))
        worst = max(worst, abs(h.height() - t.height()))
  (n, worst)
var (n0, w0) = alignment()
check "rows aligned at scroll 0", n0 >= 4 and w0 <= 1.0, $n0 & " pairs, worst " & $w0
tv.vscrollPos = 137.0
frames(30)
let (n1, w1) = alignment()
check "rows aligned after the table scrolled vertically", n1 >= 4 and w1 <= 1.0, $n1 & " pairs, worst " & $w1
let (rx0, _) = rh.screenXY()
tv.hscrollPos = 90.0
frames(30)
let (rx1, _) = rh.screenXY()
check "header stays put when the table scrolls horizontally", rx0 == rx1 and tv.hscrollPos > 0.0, $rx0 & " vs " & $rx1 & " hscroll " & $tv.hscrollPos
let (n2, w2) = alignment()
check "still aligned after horizontal scroll", n2 >= 4 and w2 <= 1.0, $n2 & " pairs, worst " & $w2
# wheel over the header scrolls the table
let before = tv.vscrollPos
let (hx, hy) = rh.center()
injectMotion(hx, hy); frames(3)
var e: sdl3.Event
e.wheel.`type` = EVENT_MOUSE_WHEEL; e.wheel.y = -3.0; e.wheel.x = 0.0; e.wheel.mouse_x = hx; e.wheel.mouse_y = hy
discard pushEvent(e); frames(30)
check "wheel over the header scrolls the table", tv.vscrollPos != before, $before & " -> " & $tv.vscrollPos
let (n3, w3) = alignment()
check "aligned after the wheel", n3 >= 4 and w3 <= 1.0, $n3 & " pairs, worst " & $w3
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
