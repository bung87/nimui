## Core UI event base class dispatching throughout the hierarchy.

import ../backend/event_base
import ../util/variant
import ./event_type
export event_base

type
  UIEvent* = ref object of EventBase
    `type`*: string
    bubble*: bool
    targetRef*: ComponentRoot
    data*: Variant
    relatedEvent*: UIEvent
    relatedComponentRef*: ComponentRoot
    value*: Variant
    previousValue*: Variant

proc newUIEvent*(eventType: string, bubble: bool = false, data: Variant = newVariant()): UIEvent =
  UIEvent(
    `type`: eventType,
    bubble: bubble,
    data: data,
    targetRef: nil,
    relatedEvent: nil,
    relatedComponentRef: nil,
    value: newVariant(),
    previousValue: newVariant()
  )

proc newUIEvent*[T: UIEvent](eventType: EventType[T], bubble: bool = false, data: Variant = newVariant()): UIEvent =
  newUIEvent(string(eventType), bubble, data)

method clone*(self: UIEvent): UIEvent {.base.} =
  result = newUIEvent(self.`type`, self.bubble, self.data)
  result.targetRef = self.targetRef
  result.value = self.value
  result.previousValue = self.previousValue
  result.canceled = self.canceled
  result.relatedEvent = self.relatedEvent
  result.relatedComponentRef = self.relatedComponentRef

method copyFrom*(self: UIEvent, other: UIEvent) {.base.} =
  discard

# Core Built-in Event Constants
let
  EventReady*                  = eventType[UIEvent]("ready")
  EventDestroy*                = eventType[UIEvent]("destroy")
  EventResize*                 = eventType[UIEvent]("resize")
  EventChange*                 = eventType[UIEvent]("change")
  EventBeforeChange*           = eventType[UIEvent]("beforechange")
  EventMove*                   = eventType[UIEvent]("move")
  EventInitialize*             = eventType[UIEvent]("initialize")
  EventSubmitStart*            = eventType[UIEvent]("submitstart")
  EventSubmit*                 = eventType[UIEvent]("submit")
  EventRendererCreated*        = eventType[UIEvent]("renderercreated")
  EventRendererDestroyed*      = eventType[UIEvent]("rendererdestroyed")
  EventHidden*                 = eventType[UIEvent]("hidden")
  EventShown*                  = eventType[UIEvent]("shown")
  EventEnabled*                = eventType[UIEvent]("enabled")
  EventDisabled*               = eventType[UIEvent]("disabled")
  EventOpen*                   = eventType[UIEvent]("open")
  EventBeforeClose*            = eventType[UIEvent]("beforeclose")
  EventClose*                  = eventType[UIEvent]("close")
  EventPropertyChange*         = eventType[UIEvent]("propertychange")
  EventComponentCreated*       = eventType[UIEvent]("componentcreated")
  EventComponentAdded*         = eventType[UIEvent]("componentadded")
  EventComponentRemoved*       = eventType[UIEvent]("componentremoved")
  EventComponentAddedToParent* = eventType[UIEvent]("componentaddedtoparent")
  EventComponentRemovedFromParent* = eventType[UIEvent]("componentremovedfromparent")
