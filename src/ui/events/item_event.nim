## Events originating from components nested within composite lists and tables.

import ./ui_event
import ./event_type
import ../core/component_base
export ui_event

type
  ItemEvent* = ref object of UIEvent
    source*: Component
    sourceEvent*: UIEvent
    itemIndex*: int

proc newItemEvent*(eventType: EventType[ItemEvent]): ItemEvent =
  ItemEvent(`type`: string(eventType), itemIndex: -1, bubble: true)

method clone*(self: ItemEvent): UIEvent =
  let c = newItemEvent(eventType[ItemEvent](self.`type`))
  c.source = self.source
  c.sourceEvent = self.sourceEvent
  c.itemIndex = self.itemIndex
  c.targetRef = self.targetRef
  c

let
  EventItemComponentEvent*       = eventType[ItemEvent]("itemcomponentevent")
  EventItemComponentClickEvent*  = eventType[ItemEvent]("itemcomponentclickevent")
  EventItemComponentChangeEvent* = eventType[ItemEvent]("itemcomponentchangeevent")
