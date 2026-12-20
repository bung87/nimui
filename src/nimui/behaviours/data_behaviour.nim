## Behaviour invalidating component data upon modification.

import ./behaviour
import ./value_behaviour
import ../core/component_root
import ../util/variant
export value_behaviour

type
  DataBehaviour* = ref object of ValueBehaviour
    dataInvalid*: bool

proc newDataBehaviour*(component: ComponentRoot): DataBehaviour =
  result = DataBehaviour(dataInvalid: false)
  result.initBehaviour(component)

method validateData*(self: DataBehaviour) {.base.} =
  discard

method invalidateData*(self: DataBehaviour) {.base.} =
  self.dataInvalid = true
  if not self.componentRef.isNil:
    self.componentRef.invalidateComponentData()

method set*(self: DataBehaviour, value: Variant) =
  if value == self.get():
    return
  self.previousValue = self.value
  self.value = value
  self.invalidateData()

method validate*(self: DataBehaviour) {.base.} =
  if self.dataInvalid:
    self.dataInvalid = false
    self.validateData()
