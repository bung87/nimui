## Rule divider base class.

import ../core/component
export component
import ../core/interfaces

type
  Rule* = ref object of Component

proc newRule*(): Rule =
  result = Rule()
  result.initComponent("Rule")
  result.addTypeClasses("Rule")
