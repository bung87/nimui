## Behaviour triggering full component redraw and styling invalidation.

import ./behaviour
import ./value_behaviour
import ../core/component_root
import ../util/variant
export value_behaviour

type
  InvalidatingBehaviour* = ref object of ValueBehaviour

proc newInvalidatingBehaviour*(component: ComponentRoot): InvalidatingBehaviour =
  result = InvalidatingBehaviour()
  result.initBehaviour(component)

method set*(self: InvalidatingBehaviour, value: Variant) =
  if value == self.value:
    return
  procCall self.ValueBehaviour.set(value)
  if not self.componentRef.isNil:
    self.componentRef.invalidateComponent()
