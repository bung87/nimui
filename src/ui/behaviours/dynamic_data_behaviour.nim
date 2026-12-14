## Dynamic behaviour that invalidates component data on updates.

import ./behaviour
import ./dynamic_behaviour
import ../core/component_root
import ../util/variant
export dynamic_behaviour

type
  DynamicDataBehaviour* = ref object of DynamicBehaviour
    dataInvalid*: bool

proc newDynamicDataBehaviour*(component: ComponentRoot): DynamicDataBehaviour =
  result = DynamicDataBehaviour(dataInvalid: false)
  result.initBehaviour(component)

method validateData*(self: DynamicDataBehaviour) {.base.} =
  discard

method invalidateData*(self: DynamicDataBehaviour) {.base.} =
  self.dataInvalid = true
  if not self.componentRef.isNil:
    self.componentRef.invalidateComponentData()

method setDynamic*(self: DynamicDataBehaviour, value: Variant) =
  if value == self.getDynamic():
    return
  self.value = value
  self.invalidateData()

method validate*(self: DynamicDataBehaviour) {.base.} =
  if self.dataInvalid:
    self.dataInvalid = false
    self.validateData()
