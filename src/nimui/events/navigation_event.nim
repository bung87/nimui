import ./ui_event
import ./event_type
export ui_event

type
  NavigationEvent* = ref object of UIEvent

let
  EventNavigationChanged* = eventType[NavigationEvent]("navigationchanged")

proc newNavigationEvent*(eventType: EventType[NavigationEvent]): NavigationEvent =
  NavigationEvent(`type`: string(eventType))

method clone*(self: NavigationEvent): UIEvent =
  let c = newNavigationEvent(eventType[NavigationEvent](self.`type`))
  c.copyFrom(self)
  c
