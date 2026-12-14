## Horizontal divider rule (<hr> equivalent).

import ./rule
export rule

type
  HorizontalRule* = ref object of Rule

proc newHorizontalRule*(): HorizontalRule =
  result = HorizontalRule()
  result.initComponent("HorizontalRule", "Rule")
  result.addTypeClasses("HorizontalRule", "Rule")
  result.addClass("horizontal-rule")
  result.height = 1.0
