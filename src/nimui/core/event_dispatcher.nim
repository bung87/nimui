## Event dispatcher contract and concrete implementation.

import ../events/ui_event
import ../events/event_type
import ../core/component_base
import ../util/event_map

type
  IEventDispatcher* = ref object of RootObj

  EventDispatcher* = ref object of IEventDispatcher
    eventMap: EventMap

proc newEventDispatcher*(): EventDispatcher =
  EventDispatcher(eventMap: newEventMap())

method registerEvent*[T: UIEvent](self: EventDispatcher, `type`: EventType[T], listener: proc(e: T) {.closure.}, priority: int = 0) {.base.} =
  discard self.eventMap.add(`type`, listener, priority)

method registerEvent*(self: EventDispatcher, `type`: string, listener: proc(e: UIEvent) {.closure.}, priority: int = 0) {.base.} =
  discard self.eventMap.add(eventType[UIEvent](`type`), listener, priority)

method hasEvent*[T: UIEvent](self: EventDispatcher, `type`: EventType[T], listener: proc(e: T) {.closure.} = nil): bool {.base.} =
  self.eventMap.listenerCount(`type`) > 0

method unregisterEvent*[T: UIEvent](self: EventDispatcher, `type`: EventType[T], listener: proc(e: T) {.closure.}) {.base.} =
  discard self.eventMap.remove(`type`, listener)

method dispatch*[T: UIEvent](self: EventDispatcher, event: T, target: Component = nil) {.base.} =
  self.eventMap.invoke(EventType[T](event.`type`), event, target)

method removeAllListeners*(self: EventDispatcher) {.base.} =
  self.eventMap.removeAll()
