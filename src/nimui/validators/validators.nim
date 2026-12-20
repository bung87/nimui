## Component-level composite validator list.

import std/options
import ../core/component_base
import ./i_validator

type
  Validators* = ref object
    component*: Component
    list*: seq[IValidator]
    areValid*: bool

proc newValidators*(component: Component = nil): Validators =
  Validators(
    component: component,
    list: @[],
    areValid: true
  )

proc len*(self: Validators): int {.inline.} =
  self.list.len

proc add*(self: Validators, validator: IValidator) =
  if validator.isNil: return
  self.list.add(validator)
  if not self.component.isNil:
    validator.setup(self.component)

proc `[]`*(self: Validators, index: int): IValidator {.inline.} =
  self.list[index]

proc setup*(self: Validators) =
  if self.component.isNil: return
  for item in self.list:
    item.setup(self.component)

proc validate*(self: Validators): bool =
  self.areValid = true
  for item in self.list:
    let r = item.validate(self.component)
    if r.isSome and not r.get():
      self.areValid = false
  self.areValid

iterator items*(self: Validators): IValidator =
  for item in self.list:
    yield item
