## Component behaviour registry managing property binding and automatic event dispatches.

import std/[tables, options]
import ../core/component_root
import ../events/ui_event
import ../util/variant
import ./behaviour
import ./default_behaviour
import ./value_behaviour
import ./data_behaviour
import ./dynamic_data_behaviour

type
  BehaviourFactory* = proc(c: ComponentRoot): Behaviour {.closure.}

  BehaviourInfo* = ref object     # ref: registry lookups must not deep-copy the entry (value objects are copied on the JS target)
    id*: string
    factory*: BehaviourFactory
    defaultValue*: Variant
    config*: Table[string, string]
    isSet*: bool
    baseIdx*: int        ## >= 0 for the shared base entries (their isSet lives in Behaviours.baseSetMask)

  Behaviours* = ref object
    componentRef*: ComponentRoot
    registry*: Table[string, BehaviourInfo]
    instances*: Table[string, Behaviour]
    cacheTable*: Table[string, Variant]
    updateOrder*: seq[string]
    autoDispatch*: Table[string, Option[bool]]
    baseSetMask*: int    ## isSet flags of the shared base entries, one bit per base id
    baseShared*: bool    ## the component uses the shared base registry (see registerBase) for ids it did not register itself

# Base behaviours (text, disabled, value, tooltip, ...) are identical for every component. Instead of building a
# BehaviourInfo + table entry for each of them in every component (the largest per-component allocation), they live in one
# shared table; their isSet flags are a bitmask on the component, so nothing is copied unless a component registers the id itself.
var baseInfos: Table[string, BehaviourInfo]
var baseIds: seq[string]

proc hasBase*(): bool = baseIds.len > 0

proc registerBase*(id: string, factory: BehaviourFactory, defaultValue: Variant = newVariant()) =
  baseInfos[id] = BehaviourInfo(id: id, factory: factory, defaultValue: defaultValue, isSet: false, baseIdx: baseIds.len)
  baseIds.add id

proc useBase*(self: Behaviours) {.inline.} = self.baseShared = true

proc lookup(self: Behaviours, id: string): BehaviourInfo =
  result = self.registry.getOrDefault(id)
  if result.isNil and self.baseShared: result = baseInfos.getOrDefault(id)

proc isSetOf(self: Behaviours, info: BehaviourInfo): bool {.inline.} =
  if info.baseIdx >= 0: (self.baseSetMask and (1 shl info.baseIdx)) != 0 else: info.isSet

proc markSet(self: Behaviours, id: string) =
  let info = self.lookup(id)
  if info.isNil: return
  if info.baseIdx >= 0: self.baseSetMask = self.baseSetMask or (1 shl info.baseIdx)
  else: info.isSet = true

iterator orderIds(self: Behaviours): string =
  ## registration order: shared base ids first (unless re-registered by the component, then they sit where it put them)
  if self.baseShared:
    for id in baseIds:
      if self.updateOrder.len == 0 or self.updateOrder.find(id) == -1: yield id
  for id in self.updateOrder: yield id

proc newBehaviours*(component: ComponentRoot): Behaviours =
  Behaviours(
    componentRef: component,
    registry: default(Table[string, BehaviourInfo]),   # only components that register their own behaviours get entries (base ones are shared)
    instances: default(Table[string, Behaviour]),     # filled lazily, usually only a few
    cacheTable: default(Table[string, Variant]),
    updateOrder: @[],
    autoDispatch: default(Table[string, Option[bool]])
  )

proc register*(self: Behaviours, id: string, factory: BehaviourFactory, defaultValue: Variant = newVariant()) =
  let info = BehaviourInfo(
    id: id,
    factory: factory,
    defaultValue: defaultValue,
    isSet: false,
    baseIdx: -1
  )
  self.registry[id] = info
  let idx = self.updateOrder.find(id)
  if idx != -1: self.updateOrder.delete(idx)
  self.updateOrder.add(id)

proc isRegistered*(self: Behaviours, id: string): bool =
  not self.lookup(id).isNil

proc find*(self: Behaviours, id: string, create: bool = true): Behaviour =
  let existing = self.instances.getOrDefault(id)     # one hash lookup (hasKey + [] hashed twice)
  if not existing.isNil: return existing

  let info = if create: self.lookup(id) else: nil
  if not info.isNil:
    let b = info.factory(self.componentRef)
    if not b.isNil:
      b.config = info.config
      b.id = id
      self.instances[id] = b
      return b

  raise newException(KeyError, "Behaviour " & id & " not found")

proc performAutoDispatch(self: Behaviours, b: Behaviour, changed: Option[bool]) =
  if not self.componentRef.isReady:
    self.autoDispatch[b.id] = changed
    return

  let autoDispatch = b.getConfigValue("autoDispatch")
  if autoDispatch.len > 0:
    let ev = newUIEvent(autoDispatch)
    if autoDispatch != "change" or changed.isNone or changed.get():
      self.componentRef.dispatchEvent(ev)

proc set*(self: Behaviours, id: string, value: Variant) =
  let b = self.find(id)
  var changed = none(bool)
  if b of ValueBehaviour:
    changed = some(ValueBehaviour(b).value != value)
  b.set(value)
  self.markSet(id)
  self.performAutoDispatch(b, changed)

proc softSet*(self: Behaviours, id: string, value: Variant) =
  if not (self.instances.hasKey(id) or not self.lookup(id).isNil): return
  let b = self.find(id)        # Haxe: find(id) creates the behaviour
  if not b.isNil and b of ValueBehaviour:
    ValueBehaviour(b).value = value

proc setDynamic*(self: Behaviours, id: string, value: Variant) =
  let b = self.find(id)
  b.setDynamic(value)
  self.markSet(id)
  self.performAutoDispatch(b, none(bool))

proc get*(self: Behaviours, id: string): Variant =
  let b = self.find(id)
  if not b.isNil:
    let info = self.lookup(id)
    if not info.isNil and not self.isSetOf(info) and not info.defaultValue.isNull and b of DefaultBehaviour:
      return info.defaultValue
    return b.get()
  newVariant()

proc getDynamic*(self: Behaviours, id: string): Variant =
  let b = self.find(id)
  if not b.isNil: b.getDynamic() else: newVariant()

proc call*(self: Behaviours, id: string, param: Variant = newVariant()): Variant =
  self.find(id).call(param)

proc validateData*(self: Behaviours) =
  for key in self.orderIds:
    if self.instances.hasKey(key):
      let b = self.instances[key]
      if b of DataBehaviour:
        DataBehaviour(b).validate()
      elif b of DynamicDataBehaviour:
        DynamicDataBehaviour(b).validate()

proc update*(self: Behaviours) =
  for key in self.orderIds:
    if self.instances.hasKey(key):
      self.instances[key].update()

proc applyDefaults*(self: Behaviours) =
  for key in self.orderIds:
    let info = self.lookup(key)
    if not info.isNil and not info.defaultValue.isNull:
      if key == "disabled" and not self.instances.hasKey(key) and info.defaultValue.kind == vkBool and not info.defaultValue.toBool():
        # the disabled behaviour starts at `false`, so setting `false` does nothing but create the instance and
        # mark it as set: do just the marking (the instance is created on first use)
        self.markSet(key)
      else:
        self.set(key, info.defaultValue)

proc ready*(self: Behaviours) =
  for id, changed in self.autoDispatch:
    if self.instances.hasKey(id):
      self.performAutoDispatch(self.instances[id], changed)
  if self.autoDispatch.len > 0: self.autoDispatch = default(Table[string, Option[bool]])

proc detach*(self: Behaviours) =
  for _, b in self.instances:
    b.detach()
  self.instances = default(Table[string, Behaviour])   # (Table.clear() deep-copies a default into every slot on the JS target)

proc dispose*(self: Behaviours) =
  self.detach()
  self.componentRef = nil
  self.registry = default(Table[string, BehaviourInfo])
