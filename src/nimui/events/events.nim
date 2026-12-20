## Internal component event controller orchestrating listener binding and cleanup.

import ../core/component_base
import ./ui_event
import ./event_type

type
  Events* = ref object of RootObj
    target*: Component

proc initEvents*(self: Events, target: Component) =
  self.target = target

proc newEvents*(target: Component): Events =
  result = Events()
  result.initEvents(target)

method register*(self: Events) {.base.} = discard
method unregister*(self: Events) {.base.} = discard
method onDispose*(self: Events) {.base.} = discard

proc registerEvent*[T: UIEvent](self: Events, `type`: EventType[T], listener: proc(e: T) {.closure.}, priority: int = 0) =
  if self.target.isNil or self.target.isDisposed: return
  self.target.registerEvent(`type`, listener, priority)

proc hasEvent*[T: UIEvent](self: Events, `type`: EventType[T]): bool =
  if self.target.isNil or self.target.isDisposed: return false
  self.target.hasEvent(`type`)

proc unregisterEvent*[T: UIEvent](self: Events, `type`: EventType[T], listener: proc(e: T) {.closure.}) =
  if self.target.isNil or self.target.isDisposed: return
  self.target.unregisterEvent(`type`, listener)

proc dispatch*[T: UIEvent](self: Events, event: T) =
  if self.target.isNil or self.target.isDisposed: return
  self.target.dispatch(event)
