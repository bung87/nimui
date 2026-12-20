## Dedicated footer container aligning actions and summary controls at the base of views.

import ./hbox
export hbox

type
  Footer* = ref object of HBox

proc newFooter*(): Footer =
  result = Footer()
  result.initComponent("Footer", "HBox", "Box")
  result.addTypeClasses("Footer", "HBox", "Box")
  Box(result).registerBoxBehaviours()
