## Horizontal orientation of the slider component.

import std/[options, math]
import ../core/component
export component
import ../components/button
import ../layouts/default_layout
import ../layouts/layout as layoutMod
import ./range
import ./horizontal_range
import ./slider
export default_layout
export slider

type
  HorizontalSlider* = ref object of Slider

  HorizontalSliderLayout* = ref object of DefaultLayout

# --- forward declarations (auto) ---
method repositionChildren*(self: HorizontalSliderLayout)
proc newHorizontalSliderLayout*(): HorizontalSliderLayout =
  HorizontalSliderLayout()

proc placeTicks(self: DefaultLayout, s: Slider, kind: string, v: Option[float], vertical: bool) =
  let r = findComponent[Range](s, "")
  if v.isNone or r.isNil or r.layout.isNil: return
  var ticks: seq[Component]
  for c in s.childComponents:
    if c.hasClass(kind & "-tick"): ticks.add c
  if ticks.len == 0: return
  let n = int((s.maxVal - s.minVal) / v.get())
  if n <= 0: return
  let padding = (if vertical: r.layout.paddingTop() + self.paddingTop() else: r.layout.paddingLeft() + self.paddingLeft())
  let tc = (if vertical: r.layout.usableHeight() else: r.layout.usableWidth()) / float(n)
  var i = 0
  for tick in ticks:
    let p = float(i) * tc + padding
    if vertical: tick.top = floor(p) else: tick.left = ceil(p)
    inc i

method repositionChildren*(self: HorizontalSliderLayout) =
  ## faithful port of Haxe HorizontalSliderLayout.repositionChildren
  procCall self.DefaultLayout.repositionChildren()
  let s = Slider(self.component)
  let r = findComponent[Range](s, "")
  let endThumb = findComponent[Button](s, "end-thumb")
  let startThumb = findComponent[Button](s, "start-thumb")
  if r.isNil or endThumb.isNil: return
  let valComp = findRangeValue(r)
  if valComp.isNil: return
  var padding = 0.0
  if not r.layout.isNil: padding = r.layout.paddingLeft()
  if not startThumb.isNil:
    startThumb.left = ceil((r.left + valComp.left) - (startThumb.width() / 2.0))
    if padding > 1 and startThumb.left mod 2.0 != 0: startThumb.left = startThumb.left + padding / 2.0
  var cx = valComp.width()
  if valComp.hidden and not s.hidden: cx = 0.0
  if s.centerVal.isSome:
    if s.endVal >= s.centerVal.get():
      endThumb.left = (r.left + valComp.left + cx) - (endThumb.width() / 2.0)
    else:
      endThumb.left = (r.left + valComp.left) - (endThumb.width() / 2.0)
      if padding > 1 and cx mod 2.0 == 0: endThumb.left = endThumb.left + padding / 2.0
  else:
    endThumb.left = ceil((r.left + valComp.left + cx) - (endThumb.width() / 2.0))
    if not startThumb.isNil and endThumb.left mod 2.0 == 0: endThumb.left = endThumb.left + 1.0
  endThumb.top = floor((s.height() - endThumb.height()) / 2.0)
  if not startThumb.isNil: startThumb.top = endThumb.top
  self.placeTicks(s, "minor", s.minorTicksVal, false)
  self.placeTicks(s, "major", s.majorTicksVal, false)

proc newHorizontalSlider*(): HorizontalSlider =
  result = HorizontalSlider()
  result.layoutFactory = proc(): Layout = newHorizontalSliderLayout()
  result.initInteractiveComponent()
  result.addTypeClasses("HorizontalSlider", "Slider", "InteractiveComponent")
  Slider(result).registerSliderBehaviours()

  result.minVal = 0.0
  result.maxVal = 100.0
  result.endVal = 0.0

  let hr = newHorizontalRange()
  hr.id = "range"
  hr.addClass("slider-value")
  discard result.addComponent(hr)

  discard result.createThumb("end-thumb")
