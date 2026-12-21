## Coordinates pointer dragging, threshold detection and bounds (port of haxe.ui.dragdrop.DragManager).

import std/[tables, options, math]
import ../core/component
export component
import ../core/screen
import ../geom/point
import ../geom/rectangle
import ../util/math_util
import ../dragdrop/drag_options
import ../events/drag_event
import ../events/mouse_event

type
  DragManager* = ref object
    dragComponents: Table[Component, DragOptions]
    dragInitiators: Table[Component, Component]
    mouseTargetToDragTarget: Table[Component, Component]
    currentComponent: Component
    currentOptions: DragOptions
    mouseOffset: Point
    downCb, checkCb, dragCb, upCb: proc(e: MouseEvent) {.closure.}

var gDragManagerInstance: DragManager = nil

proc onScreenMouseUp(self: DragManager, e: MouseEvent)
proc onScreenCheckForDrag(self: DragManager, e: MouseEvent)
proc onScreenDrag(self: DragManager, e: MouseEvent)
proc onMouseDown(self: DragManager, e: MouseEvent)

proc instance*(): DragManager =
  if gDragManagerInstance.isNil:
    let m = DragManager(
      dragComponents: initTable[Component, DragOptions](),
      dragInitiators: initTable[Component, Component](),
      mouseTargetToDragTarget: initTable[Component, Component](),
      currentComponent: nil,
      mouseOffset: newPoint())
    m.downCb = proc(e: MouseEvent) = m.onMouseDown(e)
    m.checkCb = proc(e: MouseEvent) = m.onScreenCheckForDrag(e)
    m.dragCb = proc(e: MouseEvent) = m.onScreenDrag(e)
    m.upCb = proc(e: MouseEvent) = m.onScreenMouseUp(e)
    gDragManagerInstance = m
  gDragManagerInstance

proc isDragging*(self: DragManager): bool {.inline.} = not self.currentComponent.isNil

proc isRegisteredDraggable*(self: DragManager, component: Component): bool =
  self.dragComponents.hasKey(component)

proc getDragOptions*(self: DragManager, component: Component): DragOptions =
  if self.dragComponents.hasKey(component): self.dragComponents[component] else: initDragOptions()

proc registerDraggable*(self: DragManager, component: Component, options: DragOptions = initDragOptions()): DragOptions =
  if self.isRegisteredDraggable(component): return self.dragComponents[component]
  var opts = options
  if opts.mouseTarget.isNil: opts.mouseTarget = component
  if opts.draggableStyleName.len == 0: opts.draggableStyleName = "draggable"
  if opts.draggingStyleName.len == 0: opts.draggingStyleName = "dragging"
  if opts.dragTolerance <= 0: opts.dragTolerance = 1
  self.dragComponents[component] = opts
  self.mouseTargetToDragTarget[opts.mouseTarget] = component
  if not opts.mouseTarget.hasEvent(EventMouseDown, self.downCb):
    opts.mouseTarget.registerEvent(EventMouseDown, self.downCb)
  opts.mouseTarget.addClass(opts.draggableStyleName)
  opts

proc unregisterDraggable*(self: DragManager, component: Component) =
  if not self.isRegisteredDraggable(component): return
  let opts = self.dragComponents[component]
  if self.currentComponent == component: self.currentComponent = nil
  if not opts.mouseTarget.isNil:
    opts.mouseTarget.unregisterEvent(EventMouseDown, self.downCb)
    self.mouseTargetToDragTarget.del(opts.mouseTarget)
    opts.mouseTarget.removeClass(opts.draggableStyleName)
  screen.instance().unregisterEvent(EventMouseMove, self.checkCb)
  screen.instance().unregisterEvent(EventMouseMove, self.dragCb)
  screen.instance().unregisterEvent(EventMouseUp, self.upCb)
  self.dragComponents.del(component)

proc dragInitiator*(self: DragManager, component: Component): Component =
  if self.dragInitiators.hasKey(component): self.dragInitiators[component] else: nil

proc setDragInitiator*(self: DragManager, component, initiator: Component) =
  ## Haxe Draggable.dragInitiator setter: restrict the drag handle (or turn dragging off with nil)
  if self.isRegisteredDraggable(component): self.unregisterDraggable(component)
  if initiator.isNil:
    self.dragInitiators.del(component)
    return
  self.dragInitiators[component] = initiator
  var opts = initDragOptions()
  opts.mouseTarget = initiator
  discard self.registerDraggable(component, opts)

proc onMouseDown(self: DragManager, e: MouseEvent) =
  if not self.currentComponent.isNil: return
  let target = e.target
  if not self.mouseTargetToDragTarget.hasKey(target): return
  self.currentComponent = self.mouseTargetToDragTarget[target]
  self.currentOptions = self.getDragOptions(self.currentComponent)
  self.mouseOffset = newPoint(e.screenX - self.currentComponent.left, e.screenY - self.currentComponent.top)
  screen.instance().registerEvent(EventMouseUp, self.upCb)
  screen.instance().registerEvent(EventMouseMove, self.checkCb)

proc onScreenCheckForDrag(self: DragManager, e: MouseEvent) =
  if self.currentComponent.isNil: return
  let d = distance(e.screenX - self.currentComponent.left, e.screenY - self.currentComponent.top,
                   self.mouseOffset.x, self.mouseOffset.y)
  if d > float(self.currentOptions.dragTolerance):
    screen.instance().unregisterEvent(EventMouseMove, self.checkCb)
    screen.instance().registerEvent(EventMouseMove, self.dragCb)
    self.mouseOffset.x -= self.currentOptions.dragOffsetX
    self.mouseOffset.y -= self.currentOptions.dragOffsetY
    if self.currentOptions.draggingStyleName.len > 0:
      self.currentComponent.addClass(self.currentOptions.draggingStyleName)
    self.currentComponent.dispatch(newDragEvent(EventDragStart))

proc onScreenDrag(self: DragManager, e: MouseEvent) =
  if self.currentComponent.isNil: return
  var ev = newDragEvent(EventDrag)
  let b = self.currentOptions.dragBounds
  if not b.isNil:
    let bx = clamp(e.screenX, b.left + self.mouseOffset.x, b.right - self.currentComponent.width() + self.mouseOffset.x)
    let by = clamp(e.screenY, b.top + self.mouseOffset.y, b.bottom - self.currentComponent.height() + self.mouseOffset.y)
    ev.left = bx - self.mouseOffset.x
    ev.top = by - self.mouseOffset.y
  else:
    ev.left = e.screenX - self.mouseOffset.x
    ev.top = e.screenY - self.mouseOffset.y
  self.currentComponent.dispatch(ev)
  if ev.canceled: return
  self.currentComponent.moveComponent(ev.left, ev.top)

proc onScreenMouseUp(self: DragManager, e: MouseEvent) =
  if not self.currentComponent.isNil:
    if self.currentOptions.draggingStyleName.len > 0:
      self.currentComponent.removeClass(self.currentOptions.draggingStyleName)
    self.currentComponent.dispatch(newDragEvent(EventDragEnd))
  self.currentComponent = nil
  self.mouseOffset.x = 0
  self.mouseOffset.y = 0
  screen.instance().unregisterEvent(EventMouseUp, self.upCb)
  screen.instance().unregisterEvent(EventMouseMove, self.checkCb)
  screen.instance().unregisterEvent(EventMouseMove, self.dragCb)

proc setInstance*(m: DragManager) = gDragManagerInstance = m
