## Box container laying out children in a horizontal row.

import ./box
import ../layouts/horizontal_layout
import ../layouts/horizontal_continuous_layout
import ../layouts/layout as layoutMod
export box

type
  HBox* = ref object of Box

# --- forward declarations (auto) ---
proc continuous*(self: HBox): bool
proc `continuous=`*(self: HBox, val: bool)
proc newHBox*(): HBox =
  result = HBox()
  result.layoutFactory = proc(): Layout = newHorizontalLayout()
  result.initComponent("HBox", "Box")
  result.addTypeClasses("HBox", "Box")
  Box(result).registerBoxBehaviours()

proc continuous*(self: HBox): bool =
  self.layout of HorizontalContinuousLayout

proc `continuous=`*(self: HBox, val: bool) =
  if val:
    self.layout = newHorizontalContinuousLayout()
  else:
    self.layout = newHorizontalLayout()
  self.layout.component = self
  self.invalidateComponentLayout()
