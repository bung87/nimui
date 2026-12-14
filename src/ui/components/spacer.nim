## Spacer component for filling empty gaps in container layouts.

import ../core/component
export component

type
  Spacer* = ref object of Component

proc newSpacer*(width: float = 0.0, height: float = 0.0): Spacer =
  result = Spacer()
  result.initComponent("Spacer")
  result.addTypeClasses("Spacer")
  if width > 0: result.width = width
  if height > 0: result.height = height
