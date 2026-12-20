## Standard behaviour storing and returning a single variant value.

import ./behaviour
import ../core/component_root
import ../util/variant
export behaviour

type
  DefaultBehaviour* = ref object of Behaviour
    value*: Variant

proc newDefaultBehaviour*(component: ComponentRoot): DefaultBehaviour =
  result = DefaultBehaviour(value: newVariant())
  result.initBehaviour(component)

method get*(self: DefaultBehaviour): Variant =
  self.value

method set*(self: DefaultBehaviour, value: Variant) =
  if value == self.value:
    return
  self.value = value
  procCall self.Behaviour.set(value)
