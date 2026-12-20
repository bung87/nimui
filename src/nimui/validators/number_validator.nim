## Validates numeric content matching signed integers and decimals.

import ./pattern_validator
import ../util/mini_regex
import ./validator
export pattern_validator

type
  NumberValidator* = ref object of PatternValidator

proc newNumberValidator*(): NumberValidator =
  result = NumberValidator()
  result.initValidator()
  result.pattern = re"^-?\d+(\.\d+)?$"
  result.hasPattern = true
  result.invalidMessage = "Value must be a valid number"
