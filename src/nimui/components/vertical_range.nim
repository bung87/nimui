## Vertical orientation of the range bar component.

import std/[options, math]
import ../core/component
export component
import ../geom/size as geomSize
import ../geom/point
import ../layouts/default_layout
import ../layouts/layout as layoutMod
import ./range
export default_layout
export range

type
  VerticalRange* = ref object of Range

  VerticalRangeLayout* = ref object of DefaultLayout

# --- forward declarations (auto) ---
method resizeChildren*(self: VerticalRangeLayout)
method repositionChildren*(self: VerticalRangeLayout)
method posFromCoord*(self: VerticalRange, coord: Point): float
proc newVerticalRangeLayout*(): VerticalRangeLayout =
  VerticalRangeLayout()

method resizeChildren*(self: VerticalRangeLayout) =
  procCall self.DefaultLayout.resizeChildren()
  let r = Range(self.component)
  let valComp = findRangeValue(r)
  if valComp.isNil: return

  let ucy = self.usableHeight()
  var st = r.virtualStart.get(r.startVal.get(r.minVal))
  var en = r.virtualEnd.get(r.endVal)

  let span = r.maxVal - r.minVal
  if span <= 0.0: return
  let d = ucy / span

  let startPx = (st - r.minVal) * d
  let endPx = (en - r.minVal) * d
  let cy = max(0.0, min(ucy, ceil(endPx - startPx)))

  valComp.height = cy
  valComp.hidden = (cy == 0.0)

method repositionChildren*(self: VerticalRangeLayout) =
  procCall self.DefaultLayout.repositionChildren()
  let r = Range(self.component)
  let valComp = findRangeValue(r)
  if valComp.isNil: return

  let ucy = self.usableHeight()
  let span = r.maxVal - r.minVal
  if span <= 0.0: return
  let d = ucy / span

  let st = r.virtualStart.get(r.startVal.get(r.minVal))
  let startPx = (ucy - valComp.height()) - ((st - r.minVal) * d)

  valComp.left = self.paddingLeft()
  valComp.top = floor(self.paddingTop() + startPx)

proc newVerticalRange*(): VerticalRange =
  result = VerticalRange()
  result.layoutFactory = proc(): Layout = newVerticalRangeLayout()
  result.initInteractiveComponent()
  result.addTypeClasses("VerticalRange", "Range", "InteractiveComponent")
  Range(result).registerRangeBehaviours()

  result.minVal = 0.0
  result.maxVal = 100.0
  result.startVal = none(float)
  result.endVal = 0.0

  let valComp = newComponent()
  valComp.id = "range-value"
  valComp.addClass("range-value")
  discard result.addComponent(valComp)

method posFromCoord*(self: VerticalRange, coord: Point): float =
  let ucy = self.layout.usableHeight()
  let span = self.maxVal - self.minVal
  if span <= 0.0 or ucy <= 0.0: return self.minVal

  let ypos = clamp(coord.y - self.layout.paddingTop(), 0.0, ucy)
  self.maxVal - (ypos / ucy) * span
