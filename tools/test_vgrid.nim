## VerticalGridLayout (<grid columns>): geometry invariants over several configurations
import std/[strutils, math]
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/runtime_component_builder
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/screen_impl
var failures = 0
proc check(n: string, ok: bool, info = "") =
  if not ok: inc failures; echo "FAIL  ", n, "  ", info
  else: echo "ok    ", n
applyCurrentTheme()
let scr = screen.instance()
scr.width = 500; scr.height = 400
proc build(xml: string): Component =
  let r = fromString(xml)
  discard scr.addComponent(r)
  for _ in 0 ..< 4: settle()
  r
proc kids(c: Component): seq[Component] =
  for k in c.childComponents:
    if not k.hidden: result.add k
proc near(a, b: float, e = 0.6): bool = abs(a - b) <= e

# --- 1. auto sizes: 7 labels of different widths in 3 columns
let g1 = build("""<grid id="g" columns="3" style="spacing:6px;padding:4px">
<label text="a"/><label text="mmmmmm"/><label text="bb"/>
<label text="cccccccc"/><label text="d"/><label text="eee"/>
<label text="f"/></grid>""")
let k1 = g1.kids
check "7 children laid out", k1.len == 7
# column x positions are shared down a column
check "col 0 aligned", near(k1[0].left, k1[3].left) and near(k1[0].left, k1[6].left), $k1[0].left & "," & $k1[3].left & "," & $k1[6].left
check "col 1 aligned", near(k1[1].left, k1[4].left)
check "col 2 aligned", near(k1[2].left, k1[5].left)
# column widths come from the widest cell: col0 widest = "cccccccc"
check "col 1 starts after col 0 widest + spacing", near(k1[1].left, k1[0].left + max(k1[0].width(), k1[3].width()) + 6.0), $k1[1].left
check "col 2 starts after col 1 widest + spacing", near(k1[2].left, k1[1].left + max(k1[1].width(), k1[4].width()) + 6.0), $k1[2].left
# row y positions are shared along a row
check "row 0 aligned", near(k1[0].top, k1[1].top) and near(k1[0].top, k1[2].top)
check "row 1 below row 0 by height + spacing", near(k1[3].top, k1[0].top + max(k1[0].height(), max(k1[1].height(), k1[2].height())) + 6.0), $k1[3].top
check "row 2 below row 1", k1[6].top > k1[3].top
check "padding applied (first cell at 4,4)", near(k1[0].left, 4.0) and near(k1[0].top, 4.0), $k1[0].left & "," & $k1[0].top
check "grid auto-sizes around the cells", g1.width() >= k1[2].left + k1[2].width() + 4.0 - 0.6, $g1.width()
discard scr.removeComponent(g1)

# --- 2. percent width fills the remaining space
let g2 = build("""<grid id="g" columns="2" width="300" style="spacing:0px">
<label text="fixed"/><button text="fill" percentWidth="100"/>
<label text="x"/><button text="fill2" percentWidth="100"/></grid>""")
let k2 = g2.kids
check "percent column takes the remaining width", near(k2[1].left + k2[1].width(), 300.0, 1.0), $(k2[1].left + k2[1].width())
check "both percent cells same width", near(k2[1].width(), k2[3].width()), $k2[1].width() & " " & $k2[3].width()
discard scr.removeComponent(g2)

# --- 3. explicit widths
let g3 = build("""<grid id="g" columns="2" style="spacing:2px">
<box width="80" height="20"/><box width="30" height="50"/>
<box width="40" height="10"/><box width="60" height="10"/></grid>""")
let k3 = g3.kids
check "explicit width col 0 = widest (80)", near(k3[1].left, 82.0, 0.6), $k3[1].left
check "row 0 height = tallest (50), row 1 starts after", near(k3[2].top, 52.0, 0.6), $k3[2].top
check "explicit sizes preserved", k3[0].width() == 80.0 and k3[1].height() == 50.0
discard scr.removeComponent(g3)

# --- 4. hidden children are skipped
let g4 = build("""<grid id="g" columns="2" style="spacing:0px">
<box width="10" height="10"/><box id="hid" width="10" height="10" hidden="true"/>
<box width="10" height="10"/><box width="10" height="10"/></grid>""")
let vis = g4.kids
check "hidden child does not take a cell", vis.len == 3 and near(vis[1].left, 10.0) and near(vis[2].top, 10.0), $vis.len
discard scr.removeComponent(g4)

# --- 5. fixed grid size with auto cells stays inside, columns property
let g5 = build("""<grid id="g" columns="4" width="200" height="60" style="spacing:2px"><box width="20" height="10"/><box width="20" height="10"/><box width="20" height="10"/><box width="20" height="10"/><box width="20" height="10"/></grid>""")
let k5 = g5.kids
check "4 columns: 5th child wraps to row 2", near(k5[4].left, k5[0].left) and k5[4].top > k5[0].top
check "4 cells per row", near(k5[3].top, k5[0].top)
# --- 6. left/top/percentWidth/percentHeight attributes are parsed (absolute layout)
let g6 = build("""<absolute width="200" height="100"><button text="A" left="50" top="30"/><box id="pw" percentWidth="50" percentHeight="100"/></absolute>""")
let k6 = g6.kids
check "left/top attributes position children", near(k6[0].left, 50.0) and near(k6[0].top, 30.0), $k6[0].left & "," & $k6[0].top
check "percentWidth/percentHeight attributes", near(k6[1].width(), 100.0, 1.0) and near(k6[1].height(), 100.0, 1.0), $k6[1].width() & "x" & $k6[1].height()
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
