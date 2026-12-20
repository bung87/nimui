## Default layout positioning children relative to alignments or explicit coordinates.

import std/[options, tables, math]
import ../geom/size as geomSize
import ../backend/component_base
import ./layout as layoutMod
export layoutMod
export layoutMod

type
  DefaultLayout* = ref object of Layout
    calcFullWidths*: bool
    calcFullHeights*: bool
    roundFullWidths*: bool

proc newDefaultLayout*(): DefaultLayout =
  DefaultLayout(
    calcFullWidths: false,
    calcFullHeights: false,
    roundFullWidths: false
  )

proc repositionChild*(self: DefaultLayout, child: Component) =
  if child.isNil: return
  let uSize = self.usableSize()
  var xpos = 0.0
  var ypos = 0.0

  case self.horizontalAlign(child)
  of "center":
    xpos = ((uSize.width - child.width()) / 2.0) + self.paddingLeft() + self.marginLeft(child) - self.marginRight(child)
  of "right":
    xpos = self.component.width() - (child.width() + self.paddingRight() + self.marginRight(child))
  else:
    xpos = self.paddingLeft() + self.marginLeft(child)

  case self.verticalAlign(child)
  of "center":
    ypos = ((uSize.height - child.height()) / 2.0) + self.paddingTop() + self.marginTop(child) - self.marginBottom(child)
  of "bottom":
    ypos = self.component.height() - (child.height() + self.paddingBottom() + self.marginBottom(child))
  else:
    ypos = self.paddingTop() + self.marginTop(child)

  child.left = xpos
  child.top = ypos

method repositionChildren*(self: DefaultLayout) =
  if self.component.isNil: return
  for child in self.component.childComponents:
    if not child.includeInLayout or child.hidden:
      continue
    self.repositionChild(child)

method resizeChildren*(self: DefaultLayout) =
  if self.component.isNil: return
  let uSize = self.usableSize()
  var fullW = 100.0
  var fullH = 100.0

  if self.calcFullWidths or self.calcFullHeights:
    var n1 = 0
    var n2 = 0
    for child in self.component.childComponents:
      if not child.includeInLayout or child.hidden: continue
      if self.calcFullWidths and child.percentWidth.isSome and child.percentWidth.get() == 100.0:
        inc n1
      if self.calcFullHeights and child.percentHeight.isSome and child.percentHeight.get() == 100.0:
        inc n2
    if n1 > 0: fullW = 100.0 / float(n1)
    if n2 > 0: fullH = 100.0 / float(n2)

  for child in self.component.childComponents:
    if not child.includeInLayout or child.hidden: continue

    if child.percentWidth.isSome:
      var pw = child.percentWidth.get()
      if pw == 100.0 and self.calcFullWidths:
        pw = fullW
      let cx = (uSize.width * pw) / 100.0 - self.marginLeft(child) - self.marginRight(child)
      child.width = max(0.0, cx)

    if child.percentHeight.isSome:
      var ph = child.percentHeight.get()
      if ph == 100.0 and self.calcFullHeights:
        ph = fullH
      let cy = (uSize.height * ph) / 100.0 - self.marginTop(child) - self.marginBottom(child)
      child.height = max(0.0, cy)

method cloneLayout*(self: DefaultLayout): Layout =
  let l = newDefaultLayout()
  l.calcFullWidths = self.calcFullWidths
  l.calcFullHeights = self.calcFullHeights
  l.roundFullWidths = self.roundFullWidths
  l
