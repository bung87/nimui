## Base layout class providing spatial geometry calculation, margin/padding resolution, and auto-sizing.

import std/[options, tables, math]
import ../geom/size as geomSize
import ../core/interfaces
import ../styles/style
import ../backend/component_base
export component_base

proc newLayout*(): Layout =
  Layout(component: nil)

# Margins and Padding Helpers
proc marginTop*(self: Layout, child: Component): float =
  if child.isNil or child.style.isNil: 0.0
  else: child.style.marginTop.get(0.0)

proc marginLeft*(self: Layout, child: Component): float =
  if child.isNil or child.style.isNil: 0.0
  else: child.style.marginLeft.get(0.0)

proc marginBottom*(self: Layout, child: Component): float =
  if child.isNil or child.style.isNil: 0.0
  else: child.style.marginBottom.get(0.0)

proc marginRight*(self: Layout, child: Component): float =
  if child.isNil or child.style.isNil: 0.0
  else: child.style.marginRight.get(0.0)

proc childPaddingTop*(self: Layout, child: Component): float =
  if child.isNil or child.style.isNil: 0.0
  else: child.style.paddingTop.get(0.0)

proc childPaddingLeft*(self: Layout, child: Component): float =
  if child.isNil or child.style.isNil: 0.0
  else: child.style.paddingLeft.get(0.0)

proc childPaddingBottom*(self: Layout, child: Component): float =
  if child.isNil or child.style.isNil: 0.0
  else: child.style.paddingBottom.get(0.0)

proc childPaddingRight*(self: Layout, child: Component): float =
  if child.isNil or child.style.isNil: 0.0
  else: child.style.paddingRight.get(0.0)

proc hidden*(self: Layout, c: Component = nil): bool =
  let target = if c.isNil: self.component else: c
  if target.isNil: false else: target.hidden

proc horizontalAlign*(self: Layout, child: Component): string =
  if child.isNil or child.style.isNil or child.style.horizontalAlign.isNone: "left"
  else: child.style.horizontalAlign.get()

proc verticalAlign*(self: Layout, child: Component): string =
  if child.isNil or child.style.isNil or child.style.verticalAlign.isNone: "top"
  else: child.style.verticalAlign.get()

proc fixedMinWidth*(self: Layout, child: Component): bool =
  if child.isNil or child.style.isNil or child.style.minWidth.isNone: false
  else: child.width() <= child.style.minWidth.get()

proc fixedMinHeight*(self: Layout, child: Component): bool =
  if child.isNil or child.style.isNil or child.style.minHeight.isNone: false
  else: child.height() <= child.style.minHeight.get()

# Padding & Spacing Properties
proc paddingLeft*(self: Layout): float =
  if self.component.isNil or self.component.style.isNil: 0.0
  else: self.component.style.paddingLeft.get(0.0)

proc paddingTop*(self: Layout): float =
  if self.component.isNil or self.component.style.isNil: 0.0
  else: self.component.style.paddingTop.get(0.0)

proc paddingBottom*(self: Layout): float =
  if self.component.isNil or self.component.style.isNil: 0.0
  else: self.component.style.paddingBottom.get(0.0)

proc paddingRight*(self: Layout): float =
  if self.component.isNil or self.component.style.isNil: 0.0
  else: self.component.style.paddingRight.get(0.0)

proc horizontalSpacing*(self: Layout): float =
  if self.component.isNil or self.component.style.isNil: 0.0
  else: self.component.style.horizontalSpacing.get(0.0)

proc verticalSpacing*(self: Layout): float =
  if self.component.isNil or self.component.style.isNil: 0.0
  else: self.component.style.verticalSpacing.get(0.0)

proc borderSize*(self: Layout): float =
  if self.component.isNil or self.component.style.isNil: 0.0
  else: self.component.style.borderSize.get(0.0)

# Inner Dimensions
proc innerWidth*(self: Layout): float =
  if self.component.isNil: return 0.0
  self.component.width() - (self.paddingLeft() + self.paddingRight())

proc innerHeight*(self: Layout): float =
  if self.component.isNil: return 0.0
  self.component.height() - (self.paddingTop() + self.paddingBottom())

method usableSize*(self: Layout): Size {.base.} =
  var ucx = 0.0
  var ucy = 0.0
  if not self.component.isNil:
    ucx = max(0.0, self.component.width() - (self.paddingLeft() + self.paddingRight()))
    ucy = max(0.0, self.component.height() - (self.paddingTop() + self.paddingBottom()))
  newSize(ucx, ucy)

proc usableWidth*(self: Layout): float {.inline.} =
  self.usableSize().width

proc usableHeight*(self: Layout): float {.inline.} =
  self.usableSize().height

# Lifecycle & Sizing
method resizeChildren*(self: Layout) {.base.} = discard
method repositionChildren*(self: Layout) {.base.} = discard

method applyProperties*(self: Layout, props: Table[string, string]) {.base.} = discard

method refresh*(self: Layout) {.base.} =
  if not self.component.isNil and self.component.isReady:
    self.resizeChildren()
    self.repositionChildren()

method calcAutoSize*(self: Layout, exclusions: seq[Component] = @[]): Size {.base.} =
  if self.component.isNil:
    return newSize(0.0, 0.0)

  var x1 = Inf
  var x2 = 0.0
  var y1 = Inf
  var y2 = 0.0

  for child in self.component.childComponents:
    if not child.includeInLayout or child in exclusions or child.hidden:
      continue

    let leftPos = child.left
    let topPos = child.top
    let cw = child.width()
    let ch = child.height()

    if child.percentWidth.isNone:
      if leftPos < x1:
        x1 = leftPos - self.marginLeft(child)
      if leftPos + cw > x2:
        x2 = leftPos + cw + self.marginRight(child)

    if child.percentHeight.isNone:
      if topPos < y1:
        y1 = topPos - self.marginTop(child)
      if topPos + ch > y2:
        y2 = topPos + ch + self.marginBottom(child)

  if classify(x1) == fcInf: x1 = 0.0
  if classify(y1) == fcInf: y1 = 0.0

  let w = (x2 - x1) + (self.paddingLeft() + self.paddingRight())
  let h = (y2 - y1) + (self.paddingTop() + self.paddingBottom())
  newSize(w, h)

proc calcAutoWidth*(self: Layout): float {.inline.} =
  self.calcAutoSize().width

proc calcAutoHeight*(self: Layout): float {.inline.} =
  self.calcAutoSize().height

method autoSize*(self: Layout): bool {.base.} =
  if self.component.isNil or not self.component.isReady:
    return false

  let autoW = self.component.style.isNil or self.component.style.autoWidth.get(true)
  let autoH = self.component.style.isNil or self.component.style.autoHeight.get(true)

  if not autoW and not autoH:
    return false

  let size = self.calcAutoSize()
  var changed = false

  if autoW and size.width != self.component.width():
    self.component.width = size.width
    changed = true

  if autoH and size.height != self.component.height():
    self.component.height = size.height
    changed = true

  changed

method cloneLayout*(self: Layout): Layout {.base.} =
  newLayout()
