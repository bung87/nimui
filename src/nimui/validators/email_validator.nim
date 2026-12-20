## Validates RFC-compliant email address structure.

import ../util/mini_regex
import ./validator
import ./pattern_validator
export pattern_validator

type
  EmailValidator* = ref object of PatternValidator

proc newEmailValidator*(): EmailValidator =
  result = EmailValidator()
  result.initValidator()
  result.invalidMessage = "Invalid email address"
  result.pattern = re"^[^\-@\s:&!/\\]+([\.-]?[^\-@\s:&!/\\]+)*@[^\-@\s:&!/\\\.]+([\.-]?[^\-@\s:&!/\\\.]+)*(\.[^\-@\s:&!/\\\.]{2,})+$"
  result.hasPattern = true
