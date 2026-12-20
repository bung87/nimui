## Horizontal orientation of the range bar component.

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
  HorizontalRange* = ref object of Range

  HorizontalRangeLayout* = ref object of DefaultLayout

# --- forward declarations (auto) ---
method resizeChildren*(self: HorizontalRangeLayout)
method repositionChildren*(self: HorizontalRangeLayout)
method posFromCoord*(self: HorizontalRange, coord: Point): float
proc newHorizontalRangeLayout*(): HorizontalRangeLayout =
  HorizontalRangeLayout()

method resizeChildren*(self: HorizontalRangeLayout) =
  procCall self.DefaultLayout.resizeChildren()
  let r = Range(self.component)
  let valComp = findRangeValue(r)
  if valComp.isNil: return

  let ucx = self.usableWidth()
  var st = r.virtualStart.get(r.startVal.get(r.minVal))
  var en = r.virtualEnd.get(r.endVal)

  let span = r.maxVal - r.minVal
  if span <= 0.0: return
  let d = ucx / span

  let startPx = (st - r.minVal) * d
  let endPx = (en - r.minVal) * d
  let cx = max(0.0, min(ucx, ceil(endPx - startPx)))

  valComp.width = cx
  valComp.hidden = (cx == 0.0)

method repositionChildren*(self: HorizontalRangeLayout) =
  procCall self.DefaultLayout.repositionChildren()
  let r = Range(self.component)
  let valComp = findRangeValue(r)
  if valComp.isNil: return

  let ucx = self.usableWidth()
  let span = r.maxVal - r.minVal
  if span <= 0.0: return
  let d = ucx / span

  let st = r.virtualStart.get(r.startVal.get(r.minVal))
  let startPx = (st - r.minVal) * d

  valComp.left = floor(self.paddingLeft() + startPx)
  valComp.top = self.paddingTop()

proc newHorizontalRange*(): HorizontalRange =
  result = HorizontalRange()
  result.layoutFactory = proc(): Layout = newHorizontalRangeLayout()
  result.initInteractiveComponent()
  result.addTypeClasses("HorizontalRange", "Range", "InteractiveComponent")
  Range(result).registerRangeBehaviours()

  result.minVal = 0.0
  result.maxVal = 100.0
  result.startVal = none(float)
  result.endVal = 0.0

  let valComp = newComponent()
  valComp.id = "range-value"
  valComp.addClass("range-value")
  discard result.addComponent(valComp)

method posFromCoord*(self: HorizontalRange, coord: Point): float =
  let ucx = self.layout.usableWidth()
  let span = self.maxVal - self.minVal
  if span <= 0.0 or ucx <= 0.0: return self.minVal

  let xpos = clamp(coord.x - self.layout.paddingLeft(), 0.0, ucx)
  self.minVal + (xpos / ucx) * span
