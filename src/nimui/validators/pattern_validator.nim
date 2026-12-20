## Regex pattern-based text validation.

import std/options
import ../util/mini_regex
import ../core/component_base
import ../util/variant
import ./validator
export validator

type
  PatternValidator* = ref object of Validator
    pattern*: Regex
    hasPattern*: bool

proc newPatternValidator*(patternStr: string = ""): PatternValidator =
  result = PatternValidator()
  result.initValidator()
  if patternStr.len > 0:
    result.pattern = re(patternStr)
    result.hasPattern = true

method validateString*(self: PatternValidator, s: string): Option[bool] =
  if not self.hasPattern:
    return none(bool)
  some(s.len > 0 and s.contains(self.pattern))

method setProperty*(self: PatternValidator, name: string, value: Variant) =
  if name == "pattern":
    self.pattern = re(value.toString())
    self.hasPattern = true
  else:
    procCall self.Validator.setProperty(name, value)
