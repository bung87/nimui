## Keyboard focus input events.

import ./ui_event
import ./event_type
export ui_event

type
  KeyboardEvent* = ref object of UIEvent
    keyCode*: int
    altKey*: bool
    ctrlKey*: bool
    shiftKey*: bool

proc newKeyboardEvent*(eventType: EventType[KeyboardEvent]): KeyboardEvent =
  KeyboardEvent(`type`: string(eventType), bubble: false)

method clone*(self: KeyboardEvent): UIEvent =
  let c = newKeyboardEvent(eventType[KeyboardEvent](self.`type`))
  c.targetRef = self.targetRef
  c.bubble = self.bubble
  c.keyCode = self.keyCode
  c.altKey = self.altKey
  c.ctrlKey = self.ctrlKey
  c.shiftKey = self.shiftKey
  c

let
  EventKeyDown*  = eventType[KeyboardEvent]("keydown")
  EventKeyPress* = eventType[KeyboardEvent]("keypress")
  EventKeyUp*    = eventType[KeyboardEvent]("keyup")
