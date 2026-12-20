## Collection sort order modification events.

import ./ui_event
import ./event_type
import ../constants/sort_direction
export ui_event

type
  SortEvent* = ref object of UIEvent
    direction*: SortDirection

proc newSortEvent*(eventType: EventType[SortEvent]): SortEvent =
  SortEvent(`type`: string(eventType))

method clone*(self: SortEvent): UIEvent =
  let c = newSortEvent(eventType[SortEvent](self.`type`))
  c.targetRef = self.targetRef
  c.bubble = self.bubble
  c.direction = self.direction
  c

let
  EventSortChanged* = eventType[SortEvent]("sortchanged")
