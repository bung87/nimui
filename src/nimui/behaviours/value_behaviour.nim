## Value tracking behaviour keeping current and previous state.

import ./behaviour
import ../core/component_root
import ../util/variant
export behaviour

type
  ValueBehaviour* = ref object of Behaviour
    value*: Variant
    previousValue*: Variant

proc newValueBehaviour*(component: ComponentRoot): ValueBehaviour =
  result = ValueBehaviour(value: newVariant(), previousValue: newVariant())
  result.initBehaviour(component)

method get*(self: ValueBehaviour): Variant =
  self.value

method set*(self: ValueBehaviour, value: Variant) =
  if value == self.value:
    return
  self.previousValue = self.value
  self.value = value
