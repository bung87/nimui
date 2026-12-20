## ListView variableItemSize: rows of different heights stack correctly while scrolling
import std/[strutils, math, options]
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/runtime_component_builder
import ../src/nimui/containers/list_view
import ../src/nimui/containers/scroll_view
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/screen_impl
var failures = 0
proc check(n: string, ok: bool, info = "") =
  if not ok: inc failures; echo "FAIL  ", n, "  ", info
  else: echo "ok    ", n
applyCurrentTheme()
let scr = screen.instance()
scr.width = 400; scr.height = 400
var items = ""
for i in 0 ..< 40:
  items.add "<item text=\"" & (if i mod 3 == 0: "Row " & $i & " short" else: "Row " & $i & " is a considerably longer text that wraps across a few lines here") & "\"/>"
let root = fromString("<listview id=\"lv\" width=\"150\" height=\"180\" variableItemSize=\"true\"><item-renderer><label text=\"{{text}}\" percentWidth=\"100\"/></item-renderer><data>" & items & "</data></listview>")
discard scr.addComponent(root)
for _ in 0 ..< 6: settle()
let lv = ListView(root)
let cont = findComponent[Component](lv, "scrollview-contents", false)
check "variableItemSize attribute parsed", lv.variableItemSize
proc rendered(): seq[Component] = cont.childComponents
proc noOverlap(): bool =
  let r = rendered()
  for i in 1 ..< r.len:
    if r[i].top < r[i - 1].top + r[i - 1].height() - 0.6: return false
  true
check "rows rendered at the top", rendered().len >= 3, $rendered().len
check "no overlap at the top", noOverlap()
check "rows have different heights", rendered()[0].height() != rendered()[1].height(), $rendered()[0].height() & " vs " & $rendered()[1].height()
check "first row starts at 0", abs(rendered()[0].top) < 0.6, $rendered()[0].top
# scrolling to several offsets keeps the stack consistent
var maxPos = lv.vscrollMax
check "scroll range is larger than the viewport", maxPos > 300.0, $maxPos
for pos in [37.0, 120.0, 251.0, 400.0]:
  if pos > lv.vscrollMax: continue
  lv.vscrollPos = pos
  for _ in 0 ..< 5: settle()
  check "no overlap at scroll " & $pos, noOverlap()
  check "something is visible at scroll " & $pos, rendered().len >= 2 and rendered()[0].top <= 0.6 and rendered()[^1].top + rendered()[^1].height() >= 179.0 - 0.6, $rendered()[0].top & ".." & $(rendered()[^1].top + rendered()[^1].height())
# the range grows once real heights are known (estimates replaced by measurements)
for _ in 0 ..< 4:
  lv.vscrollPos = lv.vscrollMax
  for _ in 0 ..< 5: settle()
lv.vscrollPos = lv.vscrollMax
for _ in 0 ..< 6: settle()
let last = rendered()[^1]
proc hasText(c: Component, t: string): bool =
  if t in c.text: return true
  for ch in c.childComponents:
    if hasText(ch, t): return true
check "at the end the last row is the last item (Row 39)", hasText(last, "Row 39")
check "last row's bottom meets the viewport bottom", abs(last.top + last.height() - 180.0 + 2.0) < 12.0, $(last.top + last.height())
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
