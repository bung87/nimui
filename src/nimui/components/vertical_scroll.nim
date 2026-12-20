## Vertical scrollbar with interactive paging and bounds calculation.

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
  VerticalScroll* = ref object of Scroll

  VerticalScrollLayout* = ref object of DefaultLayout

# --- forward declarations (auto) ---
method resizeChildren*(self: VerticalScrollLayout)
method repositionChildren*(self: VerticalScrollLayout)
method usableHeight*(self: VerticalScrollLayout): float
method posFromCoord*(self: VerticalScroll, coord: Point): float
method applyPageFromCoord*(self: VerticalScroll, coord: Point)
proc newVerticalScrollLayout*(): VerticalScrollLayout =
  VerticalScrollLayout()

method resizeChildren*(self: VerticalScrollLayout) =
  procCall self.DefaultLayout.resizeChildren()
  let s = Scroll(self.component)
  let thumb = findComponent[Button](s, "scroll-thumb-button")
  if thumb.isNil: return

  let m = s.maxVal - s.minVal
  let ucy = self.usableHeight()
  if m <= 0.0:
    thumb.hidden = true
  else:
    var th = if s.thumbSize.isSome: s.thumbSize.get() else: (s.pageSizeVal / m) * ucy
    th = max(self.innerWidth(), min(ucy, th))
    thumb.height = th
    thumb.hidden = false

method repositionChildren*(self: VerticalScrollLayout) =
  procCall self.DefaultLayout.repositionChildren()
  let s = Scroll(self.component)
  let deinc = findComponent[Button](s, "scroll-deinc-button")
  let inc = findComponent[Button](s, "scroll-inc-button")
  let thumb = findComponent[Button](s, "scroll-thumb-button")

  if not inc.isNil and not inc.hidden:
    inc.top = s.height() - inc.height() - self.paddingBottom()

  if not thumb.isNil and not thumb.hidden:
    let m = s.maxVal - s.minVal
    let u = max(0.0, self.usableHeight() - thumb.height())
    var y = if m > 0: ((s.posVal - s.minVal) / m) * u else: 0.0
    y += self.paddingTop()
    if not deinc.isNil and not deinc.hidden:
      y += deinc.height() + self.verticalSpacing()
    thumb.left = self.paddingLeft()
    thumb.top = y

method usableHeight*(self: VerticalScrollLayout): float =
  var ucy = self.innerHeight()
  let deinc = findComponent[Button](self.component, "scroll-deinc-button")
  let inc = findComponent[Button](self.component, "scroll-inc-button")
  if not deinc.isNil and not deinc.hidden:
    ucy -= deinc.height() + self.verticalSpacing()
  if not inc.isNil and not inc.hidden:
    ucy -= inc.height() + self.verticalSpacing()
  max(0.0, ucy)

proc newVerticalScroll*(): VerticalScroll =
  result = VerticalScroll()
  result.layoutFactory = proc(): Layout = newVerticalScrollLayout()
  result.initInteractiveComponent()
  result.addTypeClasses("VerticalScroll", "Scroll", "InteractiveComponent")
  Scroll(result).registerScrollBehaviours()

  result.minVal = 0.0
  result.maxVal = 100.0
  result.posVal = 0.0
  result.increment = 20.0
  result.height = 150.0

  discard result.createScrollButton("deinc")
  discard result.createScrollButton("thumb")
  discard result.createScrollButton("inc")

method posFromCoord*(self: VerticalScroll, coord: Point): float =
  let deinc = findComponent[Button](self, "scroll-deinc-button")
  let thumb = findComponent[Button](self, "scroll-thumb-button")

  let minY = if not deinc.isNil and not deinc.hidden: deinc.height() + self.layout.verticalSpacing() else: 0.0
  let maxY = self.layout.usableHeight() - (if not thumb.isNil: thumb.height() else: 0.0) + minY

  let ypos = clamp(coord.y, minY, maxY)
  let span = self.maxVal - self.minVal
  let ucy = maxY - minY
  if ucy <= 0.0 or span <= 0.0: return self.minVal
  self.minVal + ((ypos - minY) / ucy) * span

method applyPageFromCoord*(self: VerticalScroll, coord: Point) =
  let thumb = findComponent[Button](self, "scroll-thumb-button")
  if thumb.isNil: return
  if coord.y < thumb.screenTop():
    self.pos = self.pos - self.pageSizeVal
  elif coord.y > thumb.screenTop() + thumb.height():
    self.pos = self.pos + self.pageSizeVal
