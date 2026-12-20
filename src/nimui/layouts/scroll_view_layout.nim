## Specialized layout manager for ScrollView viewport clipping, scrollbar placement, and auto-sizing.

import std/[options, math]
import ../geom/size as geomSize
import ../geom/rectangle
import ../core/component
export component
import ../core/platform
import ../components/horizontal_scroll
import ../components/vertical_scroll
import ./default_layout
export default_layout
import ./layout as layoutMod
export layoutMod

type
  ScrollViewLayout* = ref object of DefaultLayout
    autoHideScrolls*: bool
    isHybrid*: proc(): bool      ## Haxe ComponentBase.isHybridScroller (set by ScrollView)
    isNativeScroller*: proc(): bool  ## Haxe ComponentBase.isNativeScroller (false on kha)

proc newScrollViewLayout*(): ScrollViewLayout =
  result = ScrollViewLayout(autoHideScrolls: false)

proc hybrid(self: ScrollViewLayout): bool =
  not self.isHybrid.isNil and self.isHybrid()

proc nativeMode(self: ScrollViewLayout): bool =
  self.component.native or (not self.isNativeScroller.isNil and self.isNativeScroller())

method repositionChildren*(self: ScrollViewLayout) =
  let emptyComp = findComponent[Component](self.component, "empty-contents-component", recursive = false)
  if not emptyComp.isNil:
    self.repositionChild(emptyComp)

  let contents = findComponent[Component](self.component, "scrollview-contents", recursive = false)
  if contents.isNil: return
  let hscroll = findComponent[HorizontalScroll](self.component, "", recursive = false)
  let vscroll = findComponent[VerticalScroll](self.component, "", recursive = false)
  let bSize = self.borderSize()
  let offset = if self.hybrid: bSize else: 0.0

  if not hscroll.isNil and not hscroll.hidden:
    let xpos = self.paddingLeft() + bSize - offset
    let ypos = self.component.componentHeight() - hscroll.componentHeight() - self.paddingBottom() +
               self.marginTop(hscroll) - bSize - offset
    hscroll.moveComponent(xpos, round(ypos))

  if not vscroll.isNil and not vscroll.hidden:
    let xpos = self.component.componentWidth() - vscroll.componentWidth() - self.paddingRight() +
               self.marginLeft(vscroll) - bSize - offset
    let ypos = self.paddingTop() + bSize - offset
    vscroll.moveComponent(round(xpos), ypos)

  contents.moveComponent(self.paddingLeft() + bSize, self.paddingTop() + bSize)

method resizeChildren*(self: ScrollViewLayout) =
  procCall self.DefaultLayout.resizeChildren()
  let hscroll = findComponent[HorizontalScroll](self.component, "", recursive = false)
  let vscroll = findComponent[VerticalScroll](self.component, "", recursive = false)
  let uSize = self.usableSize()
  var percentWidth = 100.0
  var percentHeight = 100.0

  for child in self.component.childComponents:
    if child != Component(hscroll) and child != Component(vscroll): continue
    var cx = none(float)
    var cy = none(float)
    if child.percentWidth.isSome:
      cx = some((uSize.width * child.percentWidth.get()) / percentWidth -
                self.marginLeft(child) - self.marginRight(child))
    if child.percentHeight.isSome:
      cy = some((uSize.height * child.percentHeight.get()) / percentHeight -
                self.marginTop(child) - self.marginBottom(child))
    if self.fixedMinWidth(child) and child.percentWidth.isSome:
      percentWidth -= child.percentWidth.get()
    if self.fixedMinHeight(child) and child.percentHeight.isSome:
      percentHeight -= child.percentHeight.get()
    if self.autoHideScrolls:
      if child == Component(hscroll) and not vscroll.isNil and not vscroll.hidden and cx.isSome:
        cx = some(cx.get() - vscroll.width())
      elif child == Component(vscroll) and not hscroll.isNil and not hscroll.hidden and cy.isSome:
        cy = some(cy.get() - hscroll.height())
    child.resizeComponent(cx.map(proc(v: float): float = max(0.0, v)),
                          cy.map(proc(v: float): float = max(0.0, v)))

method usableSize*(self: ScrollViewLayout): Size =
  let size = procCall self.DefaultLayout.usableSize()
  let hscroll = findComponent[HorizontalScroll](self.component, "", recursive = false)
  let vscroll = findComponent[VerticalScroll](self.component, "", recursive = false)

  if not hscroll.isNil and hscroll.includeInLayout and not hscroll.hidden:
    size.height -= hscroll.componentHeight() - self.marginTop(hscroll)
  if not vscroll.isNil and vscroll.includeInLayout and not vscroll.hidden:
    size.width -= vscroll.componentWidth() - self.marginLeft(vscroll)

  if self.nativeMode:
    let contents = findComponent[Component](self.component, "scrollview-contents", recursive = false)
    if not contents.isNil:
      if contents.componentWidth() > size.width: size.height -= hscrollHeight()
      if contents.componentHeight() > size.height: size.width -= vscrollWidth()

  let bSize = self.borderSize()
  size.width = max(0.0, size.width - bSize * 2.0)
  size.height = max(0.0, size.height - bSize * 2.0)
  size

method calcAutoSize*(self: ScrollViewLayout, exclusions: seq[Component] = @[]): Size =
  let hscroll = findComponent[HorizontalScroll](self.component, "", recursive = false)
  let vscroll = findComponent[VerticalScroll](self.component, "", recursive = false)

  var excl = exclusions
  if not hscroll.isNil: excl.add(hscroll)
  if not vscroll.isNil: excl.add(vscroll)

  let size = procCall self.DefaultLayout.calcAutoSize(excl)
  if not hscroll.isNil and not hscroll.hidden:
    size.height += hscroll.componentHeight()
  if not vscroll.isNil and not vscroll.hidden:
    size.width += vscroll.componentWidth()

  if self.nativeMode:
    let contents = findComponent[Component](self.component, "scrollview-contents", recursive = false)
    if not contents.isNil:
      if contents.width() > self.component.width(): size.height += hscrollHeight()
      if contents.height() > self.component.height(): size.width += vscrollWidth()

  let bSize = self.borderSize()
  size.width += bSize * 2.0
  size.height += bSize * 2.0
  size
