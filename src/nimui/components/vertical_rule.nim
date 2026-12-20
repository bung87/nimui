## Vertical divider rule.

import ./rule
export rule

type
  VerticalRule* = ref object of Rule

proc newVerticalRule*(): VerticalRule =
  result = VerticalRule()
  result.initComponent("VerticalRule", "Rule")
  result.addTypeClasses("VerticalRule", "Rule")
  result.addClass("vertical-rule")
  result.width = 1.0
