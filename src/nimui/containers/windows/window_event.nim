## Window lifecycle events (port of haxe.ui.containers.windows.WindowEvent; `window` = event target).

import ../../events/ui_event
import ../../events/event_type

type
  WindowEvent* = ref object of UIEvent

proc newWindowEvent*(eventType: EventType[WindowEvent]): WindowEvent =
  WindowEvent(`type`: string(eventType), bubble: true)

method clone*(self: WindowEvent): UIEvent =
  let c = newWindowEvent(eventType[WindowEvent](self.`type`))
  c.targetRef = self.targetRef
  c.bubble = self.bubble
  c.data = self.data
  c

let
  EventWindowMinimized*    = eventType[WindowEvent]("windowminimized")
  EventWindowMaximized*    = eventType[WindowEvent]("windowmaximized")
  EventWindowRestored*     = eventType[WindowEvent]("windowrestored")
  EventWindowBeforeClosed* = eventType[WindowEvent]("windowbeforeclosed")
  EventWindowClosed*       = eventType[WindowEvent]("windowclosed")
  EventWindowActivated*    = eventType[WindowEvent]("windowactivated")
  EventWindowDeactivated*  = eventType[WindowEvent]("windowdeactivated")
  EventWindowAdded*        = eventType[WindowEvent]("windowadded")
  EventWindowRemoved*      = eventType[WindowEvent]("windowremoved")
  EventWindowTitleChanged* = eventType[WindowEvent]("windowtitlechanged")
