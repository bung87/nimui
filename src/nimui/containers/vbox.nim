## Box container laying out children in a vertical column.

import ./box
import ../layouts/vertical_layout
import ../layouts/layout as layoutMod
export box

type
  VBox* = ref object of Box

proc newVBox*(): VBox =
  result = VBox()
  result.layoutFactory = proc(): Layout = newVerticalLayout()
  result.initComponent("VBox", "Box")
  result.addTypeClasses("VBox", "Box")
  Box(result).registerBoxBehaviours()
