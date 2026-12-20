## Configuration parameters controlling component drag interactions.

import ../core/component_base
import ../geom/rectangle

type
  DragOptions* = object
    mouseTarget*: Component
    dragOffsetX*: float
    dragOffsetY*: float
    dragTolerance*: int
    dragBounds*: Rectangle
    draggableStyleName*: string
    draggingStyleName*: string

proc initDragOptions*(): DragOptions =
  DragOptions(
    mouseTarget: nil,
    dragOffsetX: 0.0,
    dragOffsetY: 0.0,
    dragTolerance: 1,
    dragBounds: nil,
    draggableStyleName: "draggable",
    draggingStyleName: "dragging"
  )
