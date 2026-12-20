## Coordinates deferred validation passes from stage bottom to top.

import ../util/render_state
import std/algorithm
import ../core/component_root
import ../events/ui_event
import ../events/validation_event
import ../util/event_map
import ../call_later

type
  ValidationManager* = ref object
    isValidating*: bool
    isPending*: bool
    queue: seq[ComponentRoot]
    displayQueue: seq[ComponentRoot]
    events: EventMap

var gValidationManagerInstance: ValidationManager = nil

proc instance*(): ValidationManager =
  if gValidationManagerInstance.isNil:
    gValidationManagerInstance = ValidationManager(
      isValidating: false,
      isPending: false,
      queue: @[],
      displayQueue: @[],
      events: newEventMap()
    )
  gValidationManagerInstance

proc queueSortFunction(first, second: ComponentRoot): int =
  ## Down-to-top display list sorting.
  second.depth - first.depth

proc process*(self: ValidationManager)

proc add*(self: ValidationManager, item: ComponentRoot) =
  markDirty()
  if item in self.queue:
    return

  if self.isValidating:
    # Sorted insertion while a validation frame is actively processing
    var inserted = false
    for i in 0 ..< self.queue.len:
      if self.queue[i].depth <= item.depth:
        self.queue.insert(item, i)
        inserted = true
        break
    if not inserted:
      self.queue.add(item)
  else:
    self.queue.add(item)
    if not self.isPending:
      self.isPending = true
      callLater(proc() = self.process())

proc addDisplay*(self: ValidationManager, item: ComponentRoot, nextFrame: bool = true) =
  if item notin self.displayQueue:
    self.displayQueue.add(item)
  if not nextFrame:
    self.process()

proc process*(self: ValidationManager) =
  if self.isValidating or not self.isPending:
    return

  if self.queue.len == 0:
    self.isPending = false
    return

  self.isValidating = true
  if self.queue.len > 1:
    self.queue.sort(queueSortFunction)

  self.events.invoke(EventValidationStart, newValidationEvent("validationstart"))

  while self.queue.len > 0:
    let item = self.queue[0]
    self.queue.delete(0)
    if item.depth >= 0:
      item.validateComponent()

  for comp in self.displayQueue:
    comp.updateComponentDisplay()
  self.displayQueue.setLen(0)

  self.isValidating = false

  if self.queue.len > 0:
    self.isPending = true
    callLater(proc() = self.process())
  else:
    self.isPending = false

  self.events.invoke(EventValidationStop, newValidationEvent("validationstop"))

proc dispose*(self: ValidationManager) =
  self.isValidating = false
  self.isPending = false
  self.queue.setLen(0)
  self.displayQueue.setLen(0)
