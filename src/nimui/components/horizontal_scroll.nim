## Horizontal scrollbar with interactive paging and bounds calculation.

import std/[options, math]
import ../core/component
export component
import ../components/button
import ../geom/point
import ../layouts/default_layout
import ../layouts/layout as layoutMod
import ./scroll
export scroll
export default_layout

type
  HorizontalScroll* = ref object of Scroll

  HorizontalScrollLayout* = ref object of DefaultLayout

# --- forward declarations (auto) ---
method resizeChildren*(self: HorizontalScrollLayout)
method repositionChildren*(self: HorizontalScrollLayout)
method usableWidth*(self: HorizontalScrollLayout): float
method posFromCoord*(self: HorizontalScroll, coord: Point): float
method applyPageFromCoord*(self: HorizontalScroll, coord: Point)
proc newHorizontalScrollLayout*(): HorizontalScrollLayout =
  HorizontalScrollLayout()

method resizeChildren*(self: HorizontalScrollLayout) =
  procCall self.DefaultLayout.resizeChildren()
  let s = Scroll(self.component)
  let thumb = findComponent[Button](s, "scroll-thumb-button")
  if thumb.isNil: return

  let m = s.maxVal - s.minVal
  let ucx = self.usableWidth()
  if m <= 0.0:
    thumb.hidden = true
  else:
    var tw = if s.thumbSize.isSome: s.thumbSize.get() else: (s.pageSizeVal / m) * ucx
    tw = max(self.innerHeight(), min(ucx, tw))
    thumb.width = tw
    thumb.hidden = false

method repositionChildren*(self: HorizontalScrollLayout) =
  procCall self.DefaultLayout.repositionChildren()
  let s = Scroll(self.component)
  let deinc = findComponent[Button](s, "scroll-deinc-button")
  let inc = findComponent[Button](s, "scroll-inc-button")
  let thumb = findComponent[Button](s, "scroll-thumb-button")

  if not inc.isNil and not inc.hidden:
    inc.left = s.width() - inc.width() - self.paddingRight()

  if not thumb.isNil and not thumb.hidden:
    let m = s.maxVal - s.minVal
    let u = max(0.0, self.usableWidth() - thumb.width())
    var x = if m > 0: ((s.posVal - s.minVal) / m) * u else: 0.0
    x += self.paddingLeft()
    if not deinc.isNil and not deinc.hidden:
      x += deinc.width() + self.horizontalSpacing()
    thumb.left = x
    thumb.top = self.paddingTop()

method usableWidth*(self: HorizontalScrollLayout): float =
  var ucx = self.innerWidth()
  let deinc = findComponent[Button](self.component, "scroll-deinc-button")
  let inc = findComponent[Button](self.component, "scroll-inc-button")
  if not deinc.isNil and not deinc.hidden:
    ucx -= deinc.width() + self.horizontalSpacing()
  if not inc.isNil and not inc.hidden:
    ucx -= inc.width() + self.horizontalSpacing()
  max(0.0, ucx)

proc newHorizontalScroll*(): HorizontalScroll =
  result = HorizontalScroll()
  result.layoutFactory = proc(): Layout = newHorizontalScrollLayout()
  result.initInteractiveComponent()
  result.addTypeClasses("HorizontalScroll", "Scroll", "InteractiveComponent")
  Scroll(result).registerScrollBehaviours()

  result.minVal = 0.0
  result.maxVal = 100.0
  result.posVal = 0.0
  result.increment = 20.0
  result.width = 150.0

  discard result.createScrollButton("deinc")
  discard result.createScrollButton("thumb")
  discard result.createScrollButton("inc")

method posFromCoord*(self: HorizontalScroll, coord: Point): float =
  let deinc = findComponent[Button](self, "scroll-deinc-button")
  let thumb = findComponent[Button](self, "scroll-thumb-button")

  let minX = if not deinc.isNil and not deinc.hidden: deinc.width() + self.layout.horizontalSpacing() else: 0.0
  let maxX = self.layout.usableWidth() - (if not thumb.isNil: thumb.width() else: 0.0) + minX

  let xpos = clamp(coord.x, minX, maxX)
  let span = self.maxVal - self.minVal
  let ucx = maxX - minX
  if ucx <= 0.0 or span <= 0.0: return self.minVal
  self.minVal + ((xpos - minX) / ucx) * span

method applyPageFromCoord*(self: HorizontalScroll, coord: Point) =
  let thumb = findComponent[Button](self, "scroll-thumb-button")
  if thumb.isNil: return
  if coord.x < thumb.screenLeft():
    self.pos = self.pos - self.pageSizeVal
  elif coord.x > thumb.screenLeft() + thumb.width():
    self.pos = self.pos + self.pageSizeVal
