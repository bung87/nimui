## Floating tooltip component displayed adjacent to mouse cursor on hover.

import ../containers/box
export box

type
  ToolTip* = ref object of Box

proc newToolTip*(): ToolTip =
  result = ToolTip()
  result.initComponent("ToolTip", "Box")
  result.addTypeClasses("ToolTip", "Box")
