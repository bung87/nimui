## Container layout preserving explicit child x/y coordinates without layout repositioning.

import ./box
import ../layouts/absolute_layout
import ../layouts/layout as layoutMod
export box

type
  Absolute* = ref object of Box

proc newAbsolute*(): Absolute =
  result = Absolute()
  result.layoutFactory = proc(): Layout = newAbsoluteLayout()
  result.initComponent("Absolute", "Box")
  result.addTypeClasses("Absolute", "Box")
  Box(result).registerBoxBehaviours()
