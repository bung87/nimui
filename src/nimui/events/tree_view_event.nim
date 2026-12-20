## Events dispatched during tree view expansion, collapse, and node activation.

import ../core/component
export component
import ../events/ui_event
import ../events/event_type

type
  TreeViewEvent* = ref object of UIEvent
    node*: Component

proc newTreeViewEvent*(eventType: EventType[TreeViewEvent], node: Component): TreeViewEvent =
  TreeViewEvent(`type`: string(eventType), node: node, bubble: true)

method clone*(self: TreeViewEvent): UIEvent =
  let c = TreeViewEvent(`type`: self.`type`, node: self.node, bubble: self.bubble)
  c.targetRef = self.targetRef
  c.data = self.data
  c

let
  EventNodeExpanded*  = eventType[TreeViewEvent]("nodeexpanded")
  EventNodeCollapsed* = eventType[TreeViewEvent]("nodecollapsed")
