## Grid layout with a fixed number of columns, filled row by row (port of haxe.ui.layouts.VerticalGridLayout).
## Percent-width children claim the width left over by the fixed columns (this is what lets `<slider width=100%>` in a grid work).

import std/[options, tables, math, strutils]
import ../geom/size as geomSize
import ../backend/component_base
import ./layout as layoutMod
export layoutMod

type
  VerticalGridLayout* = ref object of Layout
    columnsVal: int

proc newVerticalGridLayout*(columns: int = 1): VerticalGridLayout =
  VerticalGridLayout(columnsVal: max(1, columns))

proc columns*(self: VerticalGridLayout): int = self.columnsVal
proc `columns=`*(self: VerticalGridLayout, value: int) =
  if self.columnsVal == value: return
  self.columnsVal = max(1, value)
  if not self.component.isNil: self.component.invalidateComponentLayout()

method applyProperties*(self: VerticalGridLayout, props: Table[string, string]) =
  if props.hasKey("columns"):
    try: self.columns = parseInt(props["columns"])
    except ValueError: discard

proc visibleChildren(self: VerticalGridLayout): seq[Component] =
  for c in self.component.childComponents:
    if c.includeInLayout and not c.hidden: result.add c   # Haxe: includeInLayout is false while hidden

proc rowCount(self: VerticalGridLayout): int =
  let n = self.visibleChildren().len
  result = n div self.columnsVal
  if n mod self.columnsVal != 0: inc result

proc calcColumnWidths(self: VerticalGridLayout, usable: Size, includePercentage: bool): seq[float] =
  let cols = self.columnsVal
  result = newSeq[float](cols)
  let kids = self.visibleChildren()
  for i, child in kids:
    let ci = i mod cols
    if child.percentWidth.isNone and child.componentWidth() > result[ci]:
      result[ci] = child.componentWidth()
  if includePercentage:
    var fullCounts = @[0]
    for i, child in kids:
      if child.percentWidth.isSome and child.percentWidth.get() == 100: inc fullCounts[^1]
      if (i + 1) mod cols == 0: fullCounts.add 0
    for i, child in kids:
      let ri = i div cols
      let ci = i mod cols
      if child.percentWidth.isSome:
        var pw = child.percentWidth.get()
        if pw == 100 and fullCounts[ri] != 0:
          var f = fullCounts[ri]
          if ri > 0 and fullCounts[ri - 1] != 0: f = fullCounts[ri - 1]
          pw = 100.0 / float(f)
        let cx = (usable.width * pw) / 100
        if cx > result[ci]: result[ci] = cx

proc calcRowHeights(self: VerticalGridLayout, usable: Size, includePercentage: bool): seq[float] =
  let cols = self.columnsVal
  result = newSeq[float](self.rowCount())
  let kids = self.visibleChildren()
  for i, child in kids:
    let ri = i div cols
    if child.percentHeight.isNone and child.height() > result[ri]:
      result[ri] = child.height()
  if includePercentage:
    var fullHeightRows = 0
    for i, child in kids:
      if child.percentHeight.isSome and child.percentHeight.get() == 100 and i mod cols == 0:
        inc fullHeightRows
    for i, child in kids:
      let ri = i div cols
      if child.percentHeight.isSome:
        var ph = child.percentHeight.get()
        if ph == 100 and fullHeightRows > 1: ph = 100.0 / float(fullHeightRows)
        let cy = (usable.height * ph) / 100
        if cy > result[ri]: result[ri] = cy

proc calcExplicitWidths(self: VerticalGridLayout): seq[bool] =
  result = newSeq[bool](self.columnsVal)
  for i, child in self.visibleChildren():
    if child.percentWidth.isNone and child.componentWidth() > 0: result[i mod self.columnsVal] = true

proc calcExplicitHeights(self: VerticalGridLayout): seq[bool] =
  result = newSeq[bool](self.rowCount())
  for i, child in self.visibleChildren():
    # (Haxe indexes by column here; kept, guarded against going out of range)
    let idx = i mod self.columnsVal
    if child.percentHeight.isNone and child.componentHeight() > 0 and idx < result.len: result[idx] = true

method usableSize*(self: VerticalGridLayout): Size =
  var size = procCall self.Layout.usableSize()
  for w in self.calcColumnWidths(size, false): size.width -= w
  for h in self.calcRowHeights(size, false): size.height -= h
  let n = self.component.childComponents.len
  if n > 1:
    let rows = int(ceil(float(n) / float(self.columnsVal)))
    let c = min(self.columnsVal, n)
    size.width -= self.horizontalSpacing() * float(c - 1)
    size.height -= self.verticalSpacing() * float(rows - 1)
  newSize(max(0.0, size.width), max(0.0, size.height))

method resizeChildren*(self: VerticalGridLayout) =
  let size = self.usableSize()
  let colW = self.calcColumnWidths(size, true)
  let rowH = self.calcRowHeights(size, true)
  let explW = self.calcExplicitWidths()
  let explH = self.calcExplicitHeights()
  for i, child in self.visibleChildren():
    let ci = i mod self.columnsVal
    let ri = i div self.columnsVal
    var cx = none(float)
    var cy = none(float)
    if child.percentWidth.isSome:
      cx = some(if not explW[ci]: colW[ci] else: (colW[ci] * child.percentWidth.get()) / 100)
    if child.percentHeight.isSome:
      let explicit = ri < explH.len and explH[ri]
      cy = some(if not explicit: rowH[ri] else: (rowH[ri] * child.percentHeight.get()) / 100)
    child.resizeComponent(cx, cy)

method repositionChildren*(self: VerticalGridLayout) =
  let size = self.usableSize()
  let colW = self.calcColumnWidths(size, true)
  let rowH = self.calcRowHeights(size, true)
  var xpos = self.paddingLeft()
  var ypos = self.paddingTop()
  for i, child in self.visibleChildren():
    let ci = i mod self.columnsVal
    let ri = i div self.columnsVal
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
    xpos += colW[ci] + self.horizontalSpacing()
    if ci + 1 >= self.columnsVal:
      xpos = self.paddingLeft()
      ypos += rowH[ri] + self.verticalSpacing()
