## Behaviour notifying parent and child layouts of dimension/position changes.

import ./behaviour
import ./value_behaviour
import ../core/component_root
import ../util/variant
export value_behaviour

type
  LayoutBehaviour* = ref object of ValueBehaviour

proc newLayoutBehaviour*(component: ComponentRoot): LayoutBehaviour =
  result = LayoutBehaviour()
  result.initBehaviour(component)

method set*(self: LayoutBehaviour, value: Variant) =
  if value == self.get():
    return
  procCall self.ValueBehaviour.set(value)
  if not self.componentRef.isNil:
    self.componentRef.invalidateComponentLayout()
