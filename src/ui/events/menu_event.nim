## Menu item interaction and open/close events.

import ./ui_event
import ./event_type
import ../core/component_base
export ui_event

type
  MenuEvent* = ref object of UIEvent
    menu*: Component
    menuItem*: Component

proc newMenuEvent*(eventType: EventType[MenuEvent]): MenuEvent =
  MenuEvent(`type`: string(eventType), bubble: true)

method clone*(self: MenuEvent): UIEvent =
  let c = newMenuEvent(eventType[MenuEvent](self.`type`))
  c.menu = self.menu
  c.menuItem = self.menuItem
  c.targetRef = self.targetRef
  c

let
  EventMenuSelected* = eventType[MenuEvent]("menuselected")
  EventMenuOpened*   = eventType[MenuEvent]("menuopened")
  EventMenuClosed*   = eventType[MenuEvent]("menuclosed")
