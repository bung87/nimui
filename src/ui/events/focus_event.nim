## Component focus acquisition and loss events.

import ./ui_event
import ./event_type
export ui_event

type
  FocusEvent* = ref object of UIEvent

proc newFocusEvent*(eventType: EventType[FocusEvent]): FocusEvent =
  FocusEvent(`type`: string(eventType), bubble: true)

method clone*(self: FocusEvent): UIEvent =
  let c = newFocusEvent(eventType[FocusEvent](self.`type`))
  c.targetRef = self.targetRef
  c

let
  EventFocusIn*  = eventType[FocusEvent]("focusin")
  EventFocusOut* = eventType[FocusEvent]("focusout")
