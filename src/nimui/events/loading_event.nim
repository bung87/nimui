## Resource loading progress and completion events.

import ./ui_event
import ./event_type
export ui_event

type
  LoadingEvent* = ref object of UIEvent
    progress*: float
    maxProgress*: float

proc newLoadingEvent*(eventType: EventType[LoadingEvent]): LoadingEvent =
  LoadingEvent(`type`: string(eventType))

method clone*(self: LoadingEvent): UIEvent =
  let c = newLoadingEvent(eventType[LoadingEvent](self.`type`))
  c.progress = self.progress
  c.maxProgress = self.maxProgress
  c.canceled = self.canceled
  c

let
  EventLoadingStarted*  = eventType[LoadingEvent]("loadingstarted")
  EventLoadingProgress* = eventType[LoadingEvent]("loadingprogress")
  EventLoadingComplete* = eventType[LoadingEvent]("loadingcomplete")
  EventLoadingErrored*  = eventType[LoadingEvent]("loadingerrored")
