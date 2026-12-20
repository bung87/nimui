## Renderer component data binding notification events.

import ./ui_event
import ./event_type
import ../containers/box
import ../util/variant
export ui_event

type
  ItemRendererEvent* = ref object of UIEvent
    itemRenderer*: ItemRenderer

proc newItemRendererEvent*(eventType: EventType[ItemRendererEvent], renderer: ItemRenderer): ItemRendererEvent =
  result = ItemRendererEvent(`type`: string(eventType), itemRenderer: renderer, bubble: true)
  if not renderer.isNil:
    result.data = renderer.itemData

method clone*(self: ItemRendererEvent): UIEvent =
  newItemRendererEvent(eventType[ItemRendererEvent](self.`type`), self.itemRenderer)

method copyFrom*(self: UIEvent, other: UIEvent) =
  if other of ItemRendererEvent:
    let ire = ItemRendererEvent(other)
    let this = ItemRendererEvent(self)
    this.itemRenderer = ire.itemRenderer
    if not this.itemRenderer.isNil:
      this.data = this.itemRenderer.itemData

let
  EventRendererDataChanged* = eventType[ItemRendererEvent]("datachanged")
