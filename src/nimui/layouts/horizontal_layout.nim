## Lays out children sequentially in a horizontal row, supporting CSS flex justification.

import std/options
import ../geom/size as geomSize
import ../backend/component_base
import ./default_layout
export default_layout

type
  HorizontalLayout* = ref object of DefaultLayout

proc newHorizontalLayout*(): HorizontalLayout =
  result = HorizontalLayout()
  result.calcFullWidths = true
  result.roundFullWidths = true

method usableSize*(self: HorizontalLayout): Size =
  let size = procCall self.DefaultLayout.usableSize()
  if self.component.isNil: return size

  var visibleCount = 0
  for child in self.component.childComponents:
    if not child.includeInLayout or child.hidden: continue
    inc visibleCount

    if child.width() > 0 and (child.percentWidth.isNone or self.fixedMinWidth(child)):
      size.width -= child.width() + self.marginLeft(child) + self.marginRight(child)

  if visibleCount > 1:
    size.width -= self.horizontalSpacing() * float(visibleCount - 1)

  size.width = max(0.0, size.width)
  size

method repositionChildren*(self: HorizontalLayout) =
  if self.component.isNil: return
  var xpos = self.paddingLeft()
  let uSize = self.usableSize()

  var visibleCount = 0
  for child in self.component.childComponents:
    if child.includeInLayout and not child.hidden:
      inc visibleCount

  var betweenSpace = false
  var aroundSpace  = false
  var evenlySpace  = false

  if not self.component.style.isNil and self.component.style.justifyContent.isSome:
    case self.component.style.justifyContent.get()
    of "space-between": betweenSpace = true
    of "space-around":  aroundSpace = true
    of "space-evenly":  evenlySpace = true
    else: discard

  var spacing = self.horizontalSpacing()
  if visibleCount > 1 and betweenSpace:
    spacing = uSize.width / float(visibleCount - 1) + self.horizontalSpacing()
  elif visibleCount > 0 and aroundSpace:
    spacing = (uSize.width + self.horizontalSpacing() * float(visibleCount - 1)) / float(visibleCount)
  elif visibleCount > 0 and evenlySpace:
    spacing = (uSize.width + self.horizontalSpacing() * float(visibleCount - 1)) / float(visibleCount + 1)

  for child in self.component.childComponents:
    if not child.includeInLayout or child.hidden: continue

    var ypos = 0.0
    case self.verticalAlign(child)
    of "center":
      ypos = ((uSize.height - child.height()) / 2.0) + self.paddingTop() + self.marginTop(child) - self.marginBottom(child)
    of "bottom":
      if child.height() < self.component.height():
        ypos = self.component.height() - (child.height() + self.paddingBottom() + self.marginBottom(child))
    else:
      ypos = self.paddingTop() + self.marginTop(child)

    if aroundSpace:
      child.left = xpos + spacing / 2.0 + self.marginLeft(child)
    elif evenlySpace:
      child.left = xpos + spacing + self.marginLeft(child)
    else:
      child.left = xpos + self.marginLeft(child)

    child.top = ypos
    xpos += child.width() + self.marginLeft(child) + self.marginRight(child) + spacing
