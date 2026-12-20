import std/[options, strutils]
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/runtime_component_builder
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/screen_impl
import ../src/nimui/containers/table_view
import ../src/nimui/containers/box
import ../src/nimui/containers/scroll_view
import ../src/nimui/components/column
import ../src/nimui/components/label
import ../src/nimui/util/variant
import ../src/nimui/data/data_source
applyCurrentTheme()
let scr = screen.instance()
scr.width = 420; scr.height = 480
var failures = 0
proc check(ok: bool, name: string, info = "") =
  if ok: echo "ok    ", name
  else: echo "FAIL  ", name, "  ", info; inc failures
proc sett() =
  for _ in 0 ..< 8: settle()

const data = """<data><item name="Ann" age="31" city="Paris"/><item name="Bob" age="27" city="Rome"/><item name="Cyd" age="45" city="Oslo"/></data>"""
proc rows(tv: Component): seq[Component] =
  let c = findComponent[Component](tv, "tableview-contents", recursive = true)
  if c.isNil: return @[]
  for ch in c.childComponents: result.add ch
proc cellOf(row: Component, id: string): Component =
  var c = findComponent[Component](row, id, recursive = true)
  while not c.isNil and not (c of ItemRenderer): c = c.parentComponent
  c

proc cellWidthsMatch(tv: TableView, name: string) =
  let rs = rows(tv)
  check(rs.len >= 3, name & ": rows created", $rs.len)
  if rs.len == 0: return
  let h = tv.header
  var cols: seq[Column]
  for c in h.childComponents:
    if c of Column: cols.add Column(c)
  for i, col in cols:
    let cell = cellOf(rs[0], col.id)
    check(not cell.isNil, name & ": cell for column " & col.id & " found")
    if cell.isNil: continue
    let expect = if i == cols.high: col.width() else: col.width() - rs[0].layout.horizontalSpacing()
    check(abs(cell.width() - expect) < 0.6, name & ": cell " & col.id & " width follows column",
          $cell.width() & " vs " & $expect)

# A: default renderer
let a = TableView(fromString("<tableview id=\"a\" width=\"300\" height=\"150\"><header><column id=\"name\" text=\"Name\" width=\"110\"/><column id=\"age\" text=\"Age\" width=\"60\"/><column id=\"city\" text=\"City\" width=\"100\"/></header>" & data & "</tableview>"))
discard scr.addComponent(a); sett()
cellWidthsMatch(a, "default")

# B: template cells, matched by inner component id (Haxe fillExistingRenderer)
let b = TableView(fromString("<tableview id=\"b\" width=\"300\" height=\"150\"><header><column id=\"name\" text=\"Name\" width=\"110\"/><column id=\"age\" text=\"Age\" width=\"60\"/><column id=\"city\" text=\"City\" width=\"100\"/></header><item-renderer><label id=\"city\" verticalAlign=\"center\"/></item-renderer><item-renderer><label id=\"name\" verticalAlign=\"center\"/></item-renderer>" & data & "</tableview>"))
discard scr.addComponent(b); sett()
cellWidthsMatch(b, "template")
let rb = rows(b)
if rb.len > 0:
  let n = findComponent[Label](rb[0], "name", recursive = true)
  check(not n.isNil and n.text == "Ann", "template: name cell shows data", (if n.isNil: "nil" else: n.text))
  let nc = cellOf(rb[0], "name"); let cc = cellOf(rb[0], "city")
  if not nc.isNil and not cc.isNil:
    check(nc.left < cc.left, "template: cells follow header column order (name before city)")

# C: column added directly to the header after render
let hdr = a.header
let extra = newColumn("Zip"); extra.id = "zip"; extra.width = 50.0
discard hdr.addComponent(extra); sett()
let ra = rows(a)
check(ra.len > 0 and not cellOf(ra[0], "zip").isNil, "column added to header gets a cell in existing rows")

# D: clearContents semantics (Haxe ClearTable)
let sizeBefore = a.dataSource.size()
a.clearContents(); sett()
check(a.dataSource.size() == sizeBefore, "clearContents keeps the data source", $a.dataSource.size())
check(not a.header.isNil, "clearContents keeps the header")
a.clearContents(true); sett()
check(a.header.isNil, "clearContents(true) removes the header")

# E: addColumn / removeColumn
let e = TableView(fromString("<tableview id=\"e\" width=\"300\" height=\"150\"/>"))
discard scr.addComponent(e); sett()
let c1 = e.addColumn("First Name")
check(c1.id == "First_Name", "addColumn id", c1.id)
e.removeColumn("First_Name"); sett()
var left = 0
for c in e.header.childComponents:
  if c of Column: inc left
check(left == 0, "removeColumn by id removes the column", $left)

# F: template cell with a non-label widget (must be used, not replaced by a default label)
let f = TableView(fromString("<tableview id=\"f\" width=\"300\" height=\"150\"><header><column id=\"name\" text=\"Name\" width=\"110\"/><column id=\"age\" text=\"Age\" width=\"90\"/></header><item-renderer><checkbox id=\"age\"/></item-renderer>" & data & "</tableview>"))
discard scr.addComponent(f); sett()
let rf = rows(f)
check(rf.len > 0, "custom template: rows exist")
if rf.len > 0:
  let w = findComponent[Component](rf[0], "age", recursive = true)
  check(not w.isNil and w.nodeName == "checkbox", "custom template: age cell is a checkbox", (if w.isNil: "nil" else: w.nodeName))
  let nm = findComponent[Component](rf[0], "name", recursive = true)
  check(not nm.isNil and nm.nodeName == "label", "custom template: unmatched column still gets a label")

# G: scroll-to-selection, variable item size
var big = "<data>"
for i in 0 ..< 40: big &= "<item name=\"n" & $i & "\" age=\"" & $i & "\"/>"
big &= "</data>"
let g = TableView(fromString("<tableview id=\"g\" width=\"300\" height=\"150\"><header><column id=\"name\" text=\"Name\" width=\"110\"/><column id=\"age\" text=\"Age\" width=\"60\"/></header>" & big & "</tableview>"))
discard scr.addComponent(g); sett()
check(g.vscrollPos() == 0.0, "table starts at top")
g.selectedIndex = 30; sett()
check(g.vscrollPos() > 0.0, "selectedIndex far down scrolls the table", $g.vscrollPos())
var vis = false
for r in rows(g):
  if ItemRenderer(r).itemIndex == 30 and r.top >= -1.0 and r.top + r.height() <= 125.0: vis = true
var idxs: seq[string]
for r in rows(g): idxs.add $ItemRenderer(r).itemIndex & "@" & $r.top
check(vis, "selected row 30 is rendered", idxs.join(","))
g.selectedIndex = 0; sett()
check(g.vscrollPos() == 0.0, "selecting row 0 scrolls back to top", $g.vscrollPos())
let vsz = TableView(fromString("<tableview id=\"v\" width=\"300\" height=\"150\" variableItemSize=\"true\"><header><column id=\"name\" text=\"Name\" width=\"110\"/><column id=\"age\" text=\"Age\" width=\"60\"/></header><item-renderer><label id=\"name\" text=\"x\" style=\"padding:10px;\"/></item-renderer>" & data & "</tableview>"))
discard scr.addComponent(vsz); sett()
check(rows(vsz).len == 3, "variableItemSize table renders rows", $rows(vsz).len)
echo "failures: ", failures
