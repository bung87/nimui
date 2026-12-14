## Behaviour for non-primitive, arbitrary data bindings.

import ./behaviour
import ../core/component_root
import ../util/variant
export behaviour

type
  DynamicBehaviour* = ref object of Behaviour
    value*: Variant

proc newDynamicBehaviour*(component: ComponentRoot): DynamicBehaviour =
  result = DynamicBehaviour(value: newVariant())
  result.initBehaviour(component)

method getDynamic*(self: DynamicBehaviour): Variant =
  self.value

method setDynamic*(self: DynamicBehaviour, value: Variant) =
  if value == self.value:
    return
  self.value = value

method set*(self: DynamicBehaviour, value: Variant) =
  self.setDynamic(value)
