## Flow layout wrapping children onto subsequent rows (port of haxe.ui.layouts.HorizontalContinuousLayout).

import std/options
import ../geom/size as geomSize
import ../core/component_base
import ./layout as layoutMod
import ./horizontal_layout
export horizontal_layout

type
  ComponentRectangle* = object
    component*: Component
    left*, top*, width*, height*: float

  HorizontalContinuousLayout* = ref object of HorizontalLayout

proc newHorizontalContinuousLayout*(): HorizontalContinuousLayout =
  result = HorizontalContinuousLayout()
  result.calcFullWidths = true
  result.roundFullWidths = true

method resizeChildren*(self: HorizontalContinuousLayout) = discard

method usableSize*(self: HorizontalContinuousLayout): Size =
  if self.component.autoWidth():
    return procCall self.HorizontalLayout.usableSize()
  var ucx = 0.0
  var ucy = 0.0
  if self.component.compWidth.isSome:
    ucx = self.component.componentWidth() - (self.paddingLeft() + self.paddingRight())
  if self.component.compHeight.isSome:
    ucy = self.component.componentHeight() - (self.paddingTop() + self.paddingBottom())
  newSize(ucx, ucy)

method repositionChildren*(self: HorizontalContinuousLayout) =
  let comp = self.component
  if comp.isNil: return
  if comp.autoWidth():
    procCall self.HorizontalLayout.repositionChildren()
    return
  if self.usableSize().width <= 0: return

  let ucx = comp.componentWidth() - (self.paddingLeft() + self.paddingRight())
  let ucy = comp.componentHeight() - (self.paddingTop() + self.paddingBottom())
  var dimensions: seq[seq[ComponentRectangle]]
  var heights: seq[float]
  let hs = self.horizontalSpacing()
  var row = 0
  var usedCX = 0.0
  var xpos = self.paddingLeft()
  var ypos = self.paddingTop()
  var rowCY = 0.0
  for child in comp.childComponents:
    if not child.includeInLayout or child.hidden: continue
    var rc = ComponentRectangle(component: child, left: child.left, top: child.top,
                                width: child.componentWidth(), height: child.componentHeight())
    if child.percentWidth.isSome: rc.width = (ucx * child.percentWidth.get()) / 100
    else: usedCX += hs
    if child.percentHeight.isSome: rc.height = (ucy * child.percentHeight.get()) / 100
    usedCX += rc.width
    if usedCX - hs > ucx:
      heights.add rowCY
      ypos += rowCY + self.verticalSpacing()
      xpos = self.paddingLeft()
      usedCX = rc.width + hs
      rowCY = 0
      inc row
    if dimensions.len <= row: dimensions.add @[]
    rc.left = xpos
    rc.top = ypos
    dimensions[row].add rc
    xpos += rc.width
    if rc.height > rowCY: rowCY = rc.height
  if rowCY > 0: heights.add rowCY

  var additionalSpacing: seq[float]
  var frontPadding: seq[float]
  var varyingWidths = false
  var evenlySpace = false
  if not comp.style.isNil and comp.style.justifyContent.isSome and
     comp.style.justifyContent.get() in ["space-evenly", "space-around", "space-between"]:
    evenlySpace = true
  var largestSpacing = 0.0
  var lastWidth = none(float)
  if evenlySpace:
    for r in dimensions:
      var total = 0.0
      for c in r:
        total += c.width
        if lastWidth.isNone: lastWidth = some(c.width)
        elif lastWidth.get() != c.width: varyingWidths = true
      total += hs * float(r.len - 1)
      var spacing = if r.len > 1: (ucx - total) / float(r.len - 1) else: 0.0
      var padding = 0.0
      if r.len <= 1:
        case self.horizontalAlign(r[0].component)
        of "center": padding = (ucx - total) / 2
        of "right": padding = ucx - total
        else: padding = 0
      if spacing > largestSpacing: largestSpacing = spacing
      additionalSpacing.add spacing
      frontPadding.add padding
    if not varyingWidths:
      for i in 0 ..< additionalSpacing.len:
        additionalSpacing[i] = largestSpacing
        frontPadding[i] = 0

  var x = 0
  for r in dimensions.mitems:
    let height = if x < heights.len: heights[x] else: 0.0
    var rowSpacing = hs
    if x < additionalSpacing.len: rowSpacing += additionalSpacing[x]
    let padding = if x < frontPadding.len: frontPadding[x] else: 0.0
    let spaceX = if r.len > 0: (float(r.len - 1) / float(r.len)) * rowSpacing else: 0.0
    var n = 0
    for c in r.mitems:
      case self.verticalAlign(c.component)
      of "center": c.top += (height / 2) - (c.height / 2)
      of "bottom": c.top += height - c.height
      else: discard
      if c.component.percentWidth.isSome:
        c.left += float(n) * (rowSpacing - spaceX)
        c.width -= spaceX
      else:
        c.left += float(n) * rowSpacing
      c.left += padding
      c.component.moveComponent(c.left, c.top)
      c.component.resizeComponent(c.width, c.height)
      inc n
    inc x
