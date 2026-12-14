## Drag-and-drop interaction events.

import ./ui_event
import ./event_type
export ui_event

type
  DragEvent* = ref object of UIEvent
    left*: float
    top*: float

proc newDragEvent*(eventType: EventType[DragEvent]): DragEvent =
  DragEvent(`type`: string(eventType), bubble: true)

method clone*(self: DragEvent): UIEvent =
  let c = newDragEvent(eventType[DragEvent](self.`type`))
  c.targetRef = self.targetRef
  c.bubble = self.bubble
  c.left = self.left
  c.top = self.top
  c

method copyFrom*(self: UIEvent, other: UIEvent) =
  if other of DragEvent:
    let de = DragEvent(other)
    let this = DragEvent(self)
    this.left = de.left
    this.top = de.top

let
  EventDragStart* = eventType[DragEvent]("dragstart")
  EventDrag*      = eventType[DragEvent]("drag")
  EventDragEnd*   = eventType[DragEvent]("dragend")
