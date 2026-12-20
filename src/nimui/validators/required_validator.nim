## Validates that a component value or text field is non-empty.

import std/options
import ../core/component_base
import ./validator
export validator

type
  RequiredValidator* = ref object of Validator

proc newRequiredValidator*(): RequiredValidator =
  result = RequiredValidator()
  result.initValidator()
  result.invalidMessage = "{{form.field.required}}"
  result.invalidStyleName = "required-value"

method setup*(self: RequiredValidator, component: Component) =
  component.addClass("required")

method validateString*(self: RequiredValidator, s: string): Option[bool] =
  some(s.len > 0)

method onValid*(self: RequiredValidator, component: Component) =
  component.removeClass(self.invalidStyleName, true, true)

method onInvalid*(self: RequiredValidator, component: Component) =
  component.addClass(self.invalidStyleName, true, true)
