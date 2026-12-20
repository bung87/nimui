## Horizontal box wrapping children onto subsequent rows when exceeding viewport width.

import ./box
import ../layouts/horizontal_continuous_layout
import ../layouts/layout as layoutMod
export box

type
  ContinuousHBox* = ref object of Box

proc newContinuousHBox*(): ContinuousHBox =
  result = ContinuousHBox()
  result.layoutFactory = proc(): Layout = newHorizontalContinuousLayout()
  result.initComponent("ContinuousHBox", "Box")
  result.addTypeClasses("ContinuousHBox", "Box")
  Box(result).registerBoxBehaviours()
