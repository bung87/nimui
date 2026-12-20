## Grid layout with a fixed number of rows, filled column by column
## (faithful port of haxe.ui.layouts.HorizontalGridLayout; mirrors vertical_grid_layout.nim).

import std/[options, tables, math, strutils]
import ../geom/size as geomSize
import ../backend/component_base
import ./layout as layoutMod
export layoutMod

type
  HorizontalGridLayout* = ref object of Layout
    rowsVal: int

proc newHorizontalGridLayout*(rows: int = 1): HorizontalGridLayout =
  HorizontalGridLayout(rowsVal: max(1, rows))

proc rows*(self: HorizontalGridLayout): int = self.rowsVal
proc `rows=`*(self: HorizontalGridLayout, value: int) =
  if self.rowsVal == value: return
  self.rowsVal = max(1, value)
  if not self.component.isNil: self.component.invalidateComponentLayout()

method applyProperties*(self: HorizontalGridLayout, props: Table[string, string]) =
  if props.hasKey("rows"):
    try: self.rows = parseInt(props["rows"])
    except ValueError: discard

proc visibleChildren(self: HorizontalGridLayout): seq[Component] =
  for c in self.component.childComponents:
    if c.includeInLayout and not c.hidden: result.add c   # Haxe: includeInLayout is false while hidden

proc columnCount(self: HorizontalGridLayout): int =
  let n = self.visibleChildren().len
  result = n div self.rowsVal
  if n mod self.rowsVal != 0: inc result

proc calcColumnWidths(self: HorizontalGridLayout, usable: Size, includePercentage: bool): seq[float] =
  let rows = self.rowsVal
  result = newSeq[float](self.columnCount())
  let kids = self.visibleChildren()
  for i, child in kids:
    let ci = i div rows
    if child.percentWidth.isNone and child.componentWidth() > result[ci]:
      result[ci] = child.componentWidth()
  if includePercentage:
    for i, child in kids:
      let ri = i mod rows
      let ci = i div rows
      if child.percentWidth.isSome:
        let cx = (usable.width * child.percentWidth.get()) / 100
        # Haxe reads columnWidths[rowIndex] (out of range => null => false)
        let cmp = ri < result.len and cx > result[ri]
        if cmp and rows == 1:
          result[ci] = cx
        elif usable.width > result[ci]:
          result[ci] = usable.width

proc calcRowHeights(self: HorizontalGridLayout, usable: Size, includePercentage: bool): seq[float] =
  let rows = self.rowsVal
  result = newSeq[float](rows)
  let kids = self.visibleChildren()
  for i, child in kids:
    let ri = i mod rows
    if child.percentHeight.isNone and child.componentHeight() > result[ri]:
      result[ri] = child.componentHeight()
  if includePercentage:
    for i, child in kids:
      let ri = i mod rows
      if child.percentHeight.isSome:
        let cy = (usable.height * child.percentHeight.get()) / 100
        if cy > result[ri]: result[ri] = cy

proc calcExplicitWidths(self: HorizontalGridLayout): seq[bool] =
  result = newSeq[bool](self.columnCount())
  for i, child in self.visibleChildren():
    if child.percentWidth.isNone and child.componentWidth() > 0:
      let idx = i mod self.rowsVal      # (Haxe indexes by row here; Haxe arrays grow on write)
      while result.len <= idx: result.add false
      result[idx] = true

proc calcExplicitHeights(self: HorizontalGridLayout): seq[bool] =
  result = newSeq[bool](self.rowsVal)
  for i, child in self.visibleChildren():
    if child.percentHeight.isNone and child.componentHeight() > 0:
      result[i mod self.rowsVal] = true

method usableSize*(self: HorizontalGridLayout): Size =
  var size = procCall self.Layout.usableSize()
  for w in self.calcColumnWidths(size, false): size.width -= w
  for h in self.calcRowHeights(size, false): size.height -= h
  let n = self.component.childComponents.len
  if n > 1:
    let columns = int(ceil(float(n) / float(self.rowsVal)))
    size.width -= self.horizontalSpacing() * float(columns - 1)
    size.height -= self.verticalSpacing() * float(self.rowsVal - 1)
  newSize(max(0.0, size.width), max(0.0, size.height))

method resizeChildren*(self: HorizontalGridLayout) =
  let size = self.usableSize()
  let colW = self.calcColumnWidths(size, true)
  let rowH = self.calcRowHeights(size, true)
  let explW = self.calcExplicitWidths()
  let explH = self.calcExplicitHeights()
  for i, child in self.visibleChildren():
    let ri = i mod self.rowsVal
    let ci = i div self.rowsVal
    var cx = none(float)
    var cy = none(float)
    if child.percentWidth.isSome:
      let ucx = colW[ci]
      cx = some(if ci < explW.len and not explW[ci]: ucx else: (ucx * child.percentWidth.get()) / 100)
    if child.percentHeight.isSome:
      let ucy = rowH[ri]
      cy = some(if not explH[ri]: ucy else: (ucy * child.percentHeight.get()) / 100)
    child.resizeComponent(cx, cy)

method repositionChildren*(self: HorizontalGridLayout) =
  let size = self.usableSize()
  let colW = self.calcColumnWidths(size, true)
  let rowH = self.calcRowHeights(size, true)
  var xpos = self.paddingLeft()
  var ypos = self.paddingTop()
  for i, child in self.visibleChildren():
    let ri = i mod self.rowsVal
    let ci = i div self.rowsVal
    let halign = self.horizontalAlign(child)
    let valign = self.verticalAlign(child)
    var xc = 0.0
    var yc = 0.0
    case halign
    of "center": xc = xpos + (colW[ci] - child.componentWidth()) * 0.5 + self.marginLeft(child) - self.marginRight(child)
    of "right": xc = xpos + (colW[ci] - child.componentWidth()) + self.marginLeft(child) - self.marginRight(child)
    else: xc = xpos + self.marginLeft(child) - self.marginRight(child)
    case valign
    of "center": yc = ypos + (rowH[ri] - child.componentHeight()) * 0.5 + self.marginTop(child) - self.marginBottom(child)
    of "bottom": yc = ypos + (rowH[ri] - child.componentHeight()) + self.marginTop(child) - self.marginBottom(child)
    else: yc = ypos + self.marginTop(child) - self.marginBottom(child)
    child.moveComponent(xc, yc)
    ypos += rowH[ri] + self.verticalSpacing()
    if ri + 1 >= self.rowsVal:
      ypos = self.paddingTop()
      xpos += colW[ci] + self.horizontalSpacing()
