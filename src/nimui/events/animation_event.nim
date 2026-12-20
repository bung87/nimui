## Animation lifecycle transition events.

import ./ui_event
import ./event_type
export ui_event

type
  AnimationEvent* = ref object of UIEvent
    currentTime*: float
    delta*: float
    position*: float

proc newAnimationEvent*(eventType: EventType[AnimationEvent]): AnimationEvent =
  AnimationEvent(`type`: string(eventType))

method clone*(self: AnimationEvent): UIEvent =
  let c = newAnimationEvent(eventType[AnimationEvent](self.`type`))
  c.currentTime = self.currentTime
  c.delta = self.delta
  c.position = self.position
  c

let
  EventAnimationLoaded* = eventType[AnimationEvent]("animationloaded")
  EventAnimationStart*  = eventType[AnimationEvent]("animationstart")
  EventAnimationEnd*    = eventType[AnimationEvent]("animationend")
  EventAnimationFrame*  = eventType[AnimationEvent]("animationframe")
