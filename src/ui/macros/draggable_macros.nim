## Draggable component mixin providing draggable properties, drag initiators, options, and drag events.

import ../core/component
export component
import ../dragdrop/drag_manager
import ../dragdrop/drag_options
import ../events/drag_event

template makeDraggable*(compType: typedesc) =
  ## Injects draggable properties and events into a component type.
  proc draggable*(self: compType): bool =
    drag_manager.instance().isRegisteredDraggable(Component(self))

  proc `draggable=`*(self: compType, val: bool) =
    if val:
      discard drag_manager.instance().registerDraggable(Component(self))
    else:
      drag_manager.instance().unregisterDraggable(Component(self))

  proc dragInitiator*(self: compType): Component =
    drag_manager.instance().dragInitiator(Component(self))

  proc `dragInitiator=`*(self: compType, value: Component) =
    drag_manager.instance().setDragInitiator(Component(self), value)

  proc dragOptions*(self: compType): DragOptions =
    drag_manager.instance().getDragOptions(Component(self))

  proc `dragOptions=`*(self: compType, opts: DragOptions) =
    discard drag_manager.instance().registerDraggable(Component(self), opts)

proc enableDrag*(c: Component, opts: DragOptions = initDragOptions()) =
  discard drag_manager.instance().registerDraggable(c, opts)

proc disableDrag*(c: Component) =
  drag_manager.instance().unregisterDraggable(c)
