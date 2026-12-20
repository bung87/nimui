## Base validator orchestrating style classes based on validation results.

import std/options
import ../core/component_base
import ../util/variant
import ./i_validator
export i_validator

type
  Validator* = ref object of IValidator
    applyValid*: bool
    applyInvalid*: bool
    validStyleName*: string
    invalidStyleName*: string

proc initValidator*(self: Validator) =
  self.applyValid = true
  self.applyInvalid = true
  self.validStyleName = "valid-value"
  self.invalidStyleName = "invalid-value"

proc newValidator*(): Validator =
  result = Validator()
  result.initValidator()

method onReset*(self: Validator, component: Component) {.base.} =
  component.removeClasses([self.validStyleName, self.invalidStyleName], true, true)

method onValid*(self: Validator, component: Component) {.base.} =
  component.swapClass(self.validStyleName, self.invalidStyleName, true, true)

method onInvalid*(self: Validator, component: Component) {.base.} =
  component.swapClass(self.invalidStyleName, self.validStyleName, true, true)

method validateString*(self: Validator, s: string): Option[bool] {.base.} =
  none(bool)

method validate*(self: Validator, component: Component): Option[bool] =
  if component.isNil: return none(bool)

  let str = if component.text.len > 0: component.text else: component.value.toString()
  let validOpt = self.validateString(str)

  if validOpt.isNone:
    self.onReset(component)
    return validOpt

  if validOpt.get():
    if self.applyValid: self.onValid(component)
    else: self.onReset(component)
  else:
    if self.applyInvalid: self.onInvalid(component)
    else: self.onReset(component)

  validOpt

method setProperty*(self: Validator, name: string, value: Variant) =
  case name
  of "applyValid": self.applyValid = value.toBool()
  of "applyInvalid": self.applyInvalid = value.toBool()
  of "invalidMessage": self.invalidMessage = value.toString()
  else: discard
