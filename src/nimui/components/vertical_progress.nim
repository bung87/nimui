## Progress bar rendered with vertical orientation.

import ../layouts/layout as layoutMod
import ./range
import ./vertical_range
import ./progress
export progress

type
  VerticalProgress* = ref object of Progress

proc newVerticalProgress*(): VerticalProgress =
  result = VerticalProgress()
  result.layoutFactory = proc(): Layout = newVerticalRangeLayout()
  result.initInteractiveComponent()
  result.addTypeClasses("VerticalProgress", "Progress", "Range", "InteractiveComponent")
  Range(result).registerRangeBehaviours()
  Progress(result).registerProgressBehaviours()
  result.minVal = 0.0
  result.maxVal = 100.0

  let valComp = newComponent()
  valComp.id = "progress-value"
  valComp.addClass("progress-value")
  discard result.addComponent(valComp)
