## Global application lifecycle events.

import ./ui_event
import ./event_type
export ui_event

type
  AppEvent* = ref object of UIEvent

let
  EventAppReady*   = eventType[AppEvent]("appready")
  EventAppStarted* = eventType[AppEvent]("appstarted")
  EventAppClosed*  = eventType[AppEvent]("appclosed")
  EventAppExited*  = eventType[AppEvent]("appexited")
