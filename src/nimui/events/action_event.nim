## Logical high-level action dispatch events.

import ./ui_event
import ./event_type
import ../actions/action_type
import ../util/variant
export ui_event

type
  ActionEvent* = ref object of UIEvent
    action*: ActionType
    repeater*: bool

proc newActionEvent*(eventType: EventType[ActionEvent], action: ActionType, bubble: bool = false, data: Variant = newVariant()): ActionEvent =
  ActionEvent(`type`: string(eventType), action: action, bubble: bubble, data: data, repeater: false)

method clone*(self: ActionEvent): UIEvent =
  let c = newActionEvent(eventType[ActionEvent](self.`type`), self.action, self.bubble, self.data)
  c.targetRef = self.targetRef
  c.canceled = self.canceled
  c.relatedEvent = self.relatedEvent
  c.repeater = self.repeater
  c

method copyFrom*(self: UIEvent, other: UIEvent) =
  if other of ActionEvent:
    let ae = ActionEvent(other)
    let this = ActionEvent(self)
    this.action = ae.action
    this.repeater = ae.repeater

let
  EventActionStart* = eventType[ActionEvent]("actionstart")
  EventActionEnd*   = eventType[ActionEvent]("actionend")
