## Progress bar rendered with horizontal orientation.

import ../layouts/layout as layoutMod
import ./range
import ./horizontal_range
import ./progress
export progress

type
  HorizontalProgress* = ref object of Progress

proc newHorizontalProgress*(): HorizontalProgress =
  result = HorizontalProgress()
  result.layoutFactory = proc(): Layout = newHorizontalRangeLayout()
  result.initInteractiveComponent()
  result.addTypeClasses("HorizontalProgress", "Progress", "Range", "InteractiveComponent")
  Range(result).registerRangeBehaviours()
  Progress(result).registerProgressBehaviours()
  result.minVal = 0.0
  result.maxVal = 100.0

  let valComp = newComponent()
  valComp.id = "progress-value"
  valComp.addClass("progress-value")
  discard result.addComponent(valComp)
