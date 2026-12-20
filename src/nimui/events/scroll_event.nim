## Scroll container translation events.

import ./ui_event
import ./event_type
export ui_event

type
  ScrollEvent* = ref object of UIEvent

proc newScrollEvent*(eventType: EventType[ScrollEvent]): ScrollEvent =
  ScrollEvent(`type`: string(eventType))

method clone*(self: ScrollEvent): UIEvent =
  let c = newScrollEvent(eventType[ScrollEvent](self.`type`))
  c.targetRef = self.targetRef
  c

let
  EventScrollChange* = eventType[ScrollEvent]("scrollchange")
  EventScrollStart*  = eventType[ScrollEvent]("scrollstart")
  EventScrollStop*   = eventType[ScrollEvent]("scrollstop")
  EventScroll*       = eventType[ScrollEvent]("scrollscroll")
