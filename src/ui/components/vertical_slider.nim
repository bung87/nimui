## Vertical slider component positioning draggable thumbs, filled ranges, and tick marks.

import std/[options, math]
import ../core/component
export component
import ../components/button
import ../layouts/default_layout
import ../layouts/layout as layoutMod
import ./range
import ./vertical_range
import ./slider
export default_layout
export slider

type
  VerticalSlider* = ref object of Slider

  VerticalSliderLayout* = ref object of DefaultLayout

# --- forward declarations (auto) ---
method repositionChildren*(self: VerticalSliderLayout)
proc newVerticalSliderLayout*(): VerticalSliderLayout =
  VerticalSliderLayout()

proc placeVTicks(self: DefaultLayout, s: Slider, kind: string, v: Option[float]) =
  let r = findComponent[Range](s, "")
  if v.isNone or r.isNil or r.layout.isNil: return
  var ticks: seq[Component]
  for c in s.childComponents:
    if c.hasClass(kind & "-tick"): ticks.add c
  if ticks.len == 0: return
  let n = int((s.maxVal - s.minVal) / v.get())
  if n <= 0: return
  let padding = r.layout.paddingTop() + self.paddingTop()
  let tc = r.layout.usableHeight() / float(n)
  var i = 0
  for tick in ticks:
    tick.top = floor(float(i) * tc + padding)
    inc i

method repositionChildren*(self: VerticalSliderLayout) =
  ## faithful port of Haxe VerticalSliderLayout.repositionChildren
  procCall self.DefaultLayout.repositionChildren()
  let s = Slider(self.component)
  let r = findComponent[Range](s, "")
  let endThumb = findComponent[Button](s, "end-thumb")
  let startThumb = findComponent[Button](s, "start-thumb")
  if r.isNil or endThumb.isNil: return
  let valComp = findRangeValue(r)
  if valComp.isNil: return
  var padding = 0.0
  if not r.layout.isNil: padding = r.layout.paddingTop()
  if not startThumb.isNil:
    var cy = valComp.height()
    if valComp.hidden: cy = 0.0
    startThumb.top = ceil((r.top + valComp.top + cy) - (startThumb.height() / 2.0))
    if padding > 1 and startThumb.top mod 2.0 != 0: startThumb.top = startThumb.top + padding / 2.0
    startThumb.left = floor((s.width() - startThumb.width()) / 2.0)
  if s.centerVal.isSome:
    if s.endVal >= s.centerVal.get():
      endThumb.top = ceil(r.top + valComp.top - (endThumb.height() / 2.0))
    else:
      endThumb.top = (r.top + valComp.top + valComp.height()) - (endThumb.height() / 2.0)
  else:
    endThumb.top = ceil(r.top + valComp.top - (endThumb.height() / 2.0))
    if not startThumb.isNil and endThumb.top mod 2.0 == 0: endThumb.top = endThumb.top + 1.0
  endThumb.left = floor((s.width() - endThumb.width()) / 2.0)
  self.placeVTicks(s, "minor", s.minorTicksVal)
  self.placeVTicks(s, "major", s.majorTicksVal)

proc newVerticalSlider*(): VerticalSlider =
  result = VerticalSlider()
  result.layoutFactory = proc(): Layout = newVerticalSliderLayout()
  result.initInteractiveComponent()
  result.addTypeClasses("VerticalSlider", "Slider", "InteractiveComponent")
  Slider(result).registerSliderBehaviours()

  result.minVal = 0.0
  result.maxVal = 100.0
  result.endVal = 0.0

  let vr = newVerticalRange()
  vr.id = "range"
  vr.addClass("slider-value")
  discard result.addComponent(vr)

  discard result.createThumb("end-thumb")
