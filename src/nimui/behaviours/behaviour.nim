## Base class enabling custom setter/getter logic for component properties.

import std/tables
import ../core/component_root
import ../util/variant

type
  Behaviour* = ref object of RootObj
    componentRef*: ComponentRoot
    id*: string
    config*: Table[string, string]

proc initBehaviour*(self: Behaviour, component: ComponentRoot) =
  self.componentRef = component

proc newBehaviour*(component: ComponentRoot): Behaviour =
  result = Behaviour()
  result.initBehaviour(component)

method set*(self: Behaviour, value: Variant) {.base.} =
  discard

method setDynamic*(self: Behaviour, value: Variant) {.base.} =
  self.set(value)

method get*(self: Behaviour): Variant {.base.} =
  newVariant()

method getDynamic*(self: Behaviour): Variant {.base.} =
  self.get()

method detach*(self: Behaviour) {.base.} =
  discard

method update*(self: Behaviour) {.base.} =
  discard

method call*(self: Behaviour, param: Variant = newVariant()): Variant {.base.} =
  newVariant()

proc getConfigValue*(self: Behaviour, name: string, defaultValue: string = ""): string =
  self.config.getOrDefault(name, defaultValue)

proc getConfigValueBool*(self: Behaviour, name: string, defaultValue: bool = false): bool =
  let val = self.getConfigValue(name)
  if val.len == 0: return defaultValue
  val == "true" or val == "1"
