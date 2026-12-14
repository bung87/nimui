## Validates numeric input bounds against minimum and maximum constraints.

import std/[options, strutils]
import ../core/component_base
import ../util/variant
import ./number_validator
import ./validator
import ./pattern_validator
import ../util/mini_regex
export number_validator

type
  NumberRangeValidator* = ref object of NumberValidator
    minVal*: float
    maxVal*: float

proc newNumberRangeValidator*(minVal: float = -Inf, maxVal: float = Inf): NumberRangeValidator =
  result = NumberRangeValidator(minVal: minVal, maxVal: maxVal)
  result.initValidator()
  result.pattern = re"^-?\d+(\.\d+)?$"
  result.hasPattern = true
  result.invalidMessage = "Value is out of allowed range"

method validateString*(self: NumberRangeValidator, s: string): Option[bool] =
  let patMatch = procCall self.PatternValidator.validateString(s)
  if patMatch.isNone or not patMatch.get():
    return some(false)

  try:
    let num = parseFloat(s)
    some(num >= self.minVal and num <= self.maxVal)
  except ValueError:
    some(false)

method setProperty*(self: NumberRangeValidator, name: string, value: Variant) =
  case name
  of "min": self.minVal = value.toNumber()
  of "max": self.maxVal = value.toNumber()
  else: procCall self.NumberValidator.setProperty(name, value)
