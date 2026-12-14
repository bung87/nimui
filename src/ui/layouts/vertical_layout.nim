## Lays out children sequentially in a vertical column.

import std/options
import ../geom/size as geomSize
import ../backend/component_base
import ./default_layout
export default_layout

type
  VerticalLayout* = ref object of DefaultLayout

proc newVerticalLayout*(): VerticalLayout =
  result = VerticalLayout()
  result.calcFullHeights = true

method usableSize*(self: VerticalLayout): Size =
  let size = procCall self.DefaultLayout.usableSize()
  if self.component.isNil: return size

  var visibleCount = 0
  for child in self.component.childComponents:
    if not child.includeInLayout or child.hidden: continue
    inc visibleCount

    if child.height() > 0 and (child.percentHeight.isNone or self.fixedMinHeight(child)):
      size.height -= child.height() + self.marginTop(child) + self.marginBottom(child)

  if visibleCount > 1:
    size.height -= self.verticalSpacing() * float(visibleCount - 1)

  size.height = max(0.0, size.height)
  size

method repositionChildren*(self: VerticalLayout) =
  if self.component.isNil: return
  var ypos = self.paddingTop()
  let uSize = self.usableSize()

  for child in self.component.childComponents:
    if not child.includeInLayout or child.hidden: continue

    var xpos = 0.0
    case self.horizontalAlign(child)
    of "center":
      xpos = ((uSize.width - child.width()) / 2.0) + self.paddingLeft() + self.marginLeft(child) - self.marginRight(child)
    of "right":
      if child.width() < self.component.width():
        xpos = self.component.width() - (child.width() + self.paddingRight() + self.marginRight(child))
    else:
      xpos = self.paddingLeft() + self.marginLeft(child)

    child.left = xpos
    child.top = ypos + self.marginTop(child)
    ypos += child.height() + self.marginTop(child) + self.marginBottom(child) + self.verticalSpacing()
