## HorizontalGridLayout: render + geometry checks (3 rows, column-major fill)
import std/[os, options, strutils]
import pixie
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/containers/box
import ../src/nimui/components/button
import ../src/nimui/layouts/horizontal_grid_layout
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/screen_impl

var failures = 0
proc check(n: string, ok: bool, info = "") =
  if not ok: inc failures; echo "FAIL  ", n, "  ", info
  else: echo "ok    ", n

applyCurrentTheme()
let scr = screen.instance()
scr.width = 360; scr.height = 220

proc mk(txt: string, h = 0.0): Button =
  result = newButton(txt)
  if h > 0: result.height = h

let g = newBox()
g.layout = newHorizontalGridLayout(3)
g.width = 340
var btns: seq[Button]
for (t, h) in [("A1",0.0),("A2 long text",0.0),("A3",0.0),("B1 wide button",0.0),("B2",0.0),("B3",0.0),("C1",0.0),("C2",0.0),("C3 tall",40.0)]:
  let b = mk(t, h); btns.add b; discard g.addComponent(b)
discard scr.addComponent(g)
g.applyInlineStyle("spacing:6px;padding:6px;border:1px solid #888888")
for _ in 0 ..< 3: settle()

# column-major: A1,A2,A3 share column 0 (stacked), B* column 1, C* column 2
check "col0 same left", btns[0].left == btns[1].left and btns[1].left == btns[2].left
check "col1 right of col0", btns[3].left > btns[0].left + btns[1].width()
check "col2 right of col1", btns[6].left > btns[3].left + btns[3].width()
check "rows stacked", btns[1].top > btns[0].top + btns[0].height() and btns[2].top > btns[1].top
check "row 0 aligned", btns[0].top == btns[3].top and btns[3].top == btns[6].top
check "row 2 aligned", btns[2].top == btns[5].top and btns[5].top == btns[8].top
check "no overlap col0/col1", btns[3].left >= btns[0].left + max(btns[0].width(), btns[1].width())
check "tall row grows", btns[8].height() == 40.0
for b in btns: echo b.text, " ", b.left, ",", b.top, " ", b.width(), "x", b.height()
echo "grid ", g.width(), "x", g.height(), " custom pad=", g.customStyle.paddingLeft, " style pad=", g.style.paddingLeft, " sp=", g.style.horizontalSpacing, " ss=[", g.styleString, "]"

let img = newImage(360, 220)
renderScreen(img)
img.writeFile(paramStr(1))

# rows=1 with a percent child behaves like a horizontal row filling width
g.layout = newHorizontalGridLayout(1)
g.invalidateComponentLayout(); settle(); settle()
check "rows=1 is a single row", btns[0].top == btns[8].top
check "rows=1 left-to-right", btns[1].left > btns[0].left and btns[8].left > btns[7].left
# <hgrid rows="2"> tag (nimui extension)
import ../src/nimui/runtime_component_builder
let hg = fromString("<hgrid rows=\"2\" style=\"spacing:6px\"><button id=\"p\" text=\"1\"/><button id=\"q\" text=\"2\"/><button id=\"r\" text=\"3\"/></hgrid>")
discard scr.addComponent(hg)
for _ in 0 ..< 3: settle()
let p1 = findComponent[Component](hg, "p")
let q1 = findComponent[Component](hg, "q")
let r1 = findComponent[Component](hg, "r")
check "hgrid tag: col-major fill", p1.left == q1.left and q1.top > p1.top and r1.left > p1.left and r1.top == p1.top
echo "failures: ", failures
