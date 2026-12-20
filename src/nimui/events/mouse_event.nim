## Mouse, cursor pointer, and touch screen input events.

import ./ui_event
import ./event_type
export ui_event

type
  MouseEvent* = ref object of UIEvent
    screenX*: float
    screenY*: float
    buttonDown*: bool
    delta*: float
    touchEvent*: bool
    ctrlKey*: bool
    shiftKey*: bool

proc newMouseEvent*(eventType: EventType[MouseEvent]): MouseEvent =
  result = MouseEvent(
    `type`: string(eventType),
    bubble: false
  )

method clone*(self: MouseEvent): UIEvent =
  let c = newMouseEvent(eventType[MouseEvent](self.`type`))
  c.targetRef = self.targetRef
  c.bubble = self.bubble
  c.data = self.data
  c.canceled = self.canceled
  c.screenX = self.screenX
  c.screenY = self.screenY
  c.buttonDown = self.buttonDown
  c.delta = self.delta
  c.touchEvent = self.touchEvent
  c.ctrlKey = self.ctrlKey
  c.shiftKey = self.shiftKey
  c

let
  EventMouseMove*       = eventType[MouseEvent]("mousemove")
  EventMouseOver*       = eventType[MouseEvent]("mouseover")
  EventMouseOut*        = eventType[MouseEvent]("mouseout")
  EventMouseDown*       = eventType[MouseEvent]("mousedown")
  EventMouseUp*         = eventType[MouseEvent]("mouseup")
  EventMouseWheel*      = eventType[MouseEvent]("mousewheel")
  EventClick*           = eventType[MouseEvent]("click")
  EventDblClick*        = eventType[MouseEvent]("doubleclick")
  EventRightClick*      = eventType[MouseEvent]("rightclick")
  EventRightMouseDown*  = eventType[MouseEvent]("rightmousedown")
  EventRightMouseUp*    = eventType[MouseEvent]("rightmouseup")
  EventMiddleClick*     = eventType[MouseEvent]("middleclick")
  EventMiddleMouseDown* = eventType[MouseEvent]("middlemousedown")
  EventMiddleMouseUp*   = eventType[MouseEvent]("middlemouseup")
