## Container featuring draggable divider handles (port of haxe.ui.containers.Splitter).

import std/[options, algorithm]
import ../core/component
export component
import ../core/interactive_component
import ../core/composite_builder
import ../core/screen
import ../containers/box
import ../components/image
import ../geom/point
import ../layouts/layout as layoutMod
import ../events/events
import ../events/ui_event
import ../events/mouse_event
export interactive_component
export events

type
  SizerGripper* = ref object of InteractiveComponent

  Splitter* = ref object of Box
    splitterEvents*: Events

  SplitterBuilder* = ref object of CompositeBuilder
    splitterClass*: string

  SplitterEvents* = ref object of Events
    splitter*: Splitter
    currentGripper*: SizerGripper
    dragFromX*, dragFromY*, dragPrevCX*, dragPrevCY*, dragTotalCX*, dragTotalCY*: float
    moveListener: proc(e: MouseEvent) {.closure.}
    upListener: proc(e: MouseEvent) {.closure.}
    downListener: proc(e: MouseEvent) {.closure.}

proc newSizerGripper*(): SizerGripper =
  result = SizerGripper()
  result.initInteractiveComponent()
  result.addTypeClasses("SizerGripper", "InteractiveComponent")
  discard result.addComponent(newImage())
  let selfRef = result
  # Track pointer hover like buttons do: CSS :hover on a gripper otherwise
  # never applies normally, and once added after a drag it stayed forever.
  result.registerEvent(EventMouseOver, proc(e: MouseEvent) = selfRef.addClass(":hover"))
  result.registerEvent(EventMouseOut, proc(e: MouseEvent) = selfRef.removeClass(":hover"))

method handleResize*(self: SplitterEvents, prev, next: Component, event: MouseEvent) {.base.} = discard

proc usableAfter*(usableNow: float, prev, next: Component, prevCX, nextCX: float): float =
  result = usableNow
  if not prev.isNil and prev.percentWidth.isNone: result += prev.width() - prevCX
  if not next.isNil and next.percentWidth.isNone: result += next.width() - nextCX

proc usableAfterV*(usableNow: float, prev, next: Component, prevCY, nextCY: float): float =
  result = usableNow
  if not prev.isNil and prev.percentHeight.isNone: result += prev.height() - prevCY
  if not next.isNil and next.percentHeight.isNone: result += next.height() - nextCY

proc gripperClass(self: SplitterEvents): string =
  SplitterBuilder(self.splitter.compositeBuilder).splitterClass

proc grippers(self: SplitterEvents): seq[Component] =
  for c in self.splitter.childComponents:
    if c of SizerGripper: result.add c

method onGripperMouseDown*(self: SplitterEvents, e: MouseEvent) {.base.} =
  let g = SizerGripper(e.target)
  self.currentGripper = g
  self.dragFromX = e.screenX
  self.dragFromY = e.screenY
  let index = self.splitter.getComponentIndex(g)
  let prev = self.splitter.getComponentAt(index - 1)
  let next = self.splitter.getComponentAt(index + 1)
  self.dragPrevCX = if prev.isNil: 0.0 else: prev.width()
  self.dragPrevCY = if prev.isNil: 0.0 else: prev.height()
  self.dragTotalCX = self.dragPrevCX + (if next.isNil: 0.0 else: next.width())
  self.dragTotalCY = self.dragPrevCY + (if next.isNil: 0.0 else: next.height())
  let selfRef = self
  self.moveListener = proc(me: MouseEvent) =
    if selfRef.currentGripper.isNil: return
    selfRef.currentGripper.addClass(":down")
    let i = selfRef.splitter.getComponentIndex(selfRef.currentGripper)
    selfRef.handleResize(selfRef.splitter.getComponentAt(i - 1), selfRef.splitter.getComponentAt(i + 1), me)
  self.upListener = proc(me: MouseEvent) =
    if selfRef.currentGripper.isNil: return
    selfRef.currentGripper.removeClass(":down")
    # Sync the generic pointer-over flag too: a drag can move/rebuild the gripper
    # bounds mid-move and leave the flag stale, which would keep :hover forever.
    let over = selfRef.currentGripper.hitTest(me.screenX, me.screenY)
    selfRef.currentGripper.mouseOverFlag = over
    if over:
      selfRef.currentGripper.addClass(":hover")
    else:
      selfRef.currentGripper.removeClass(":hover")
    selfRef.currentGripper = nil
    screen.instance().unregisterEvent(EventMouseMove, selfRef.moveListener)
    screen.instance().unregisterEvent(EventMouseUp, selfRef.upListener)
  screen.instance().registerEvent(EventMouseMove, self.moveListener)
  screen.instance().registerEvent(EventMouseUp, self.upListener)

method register*(self: SplitterEvents) =
  let selfRef = self
  if self.downListener.isNil:
    self.downListener = proc(e: MouseEvent) = selfRef.onGripperMouseDown(e)
  for g in self.grippers():
    if not g.hasEvent(EventMouseDown, self.downListener): g.registerEvent(EventMouseDown, self.downListener)

method unregister*(self: SplitterEvents) =
  for g in self.grippers():
    g.unregisterEvent(EventMouseDown, self.downListener)

proc splitterClassOf(sp: Splitter): string = SplitterBuilder(sp.compositeBuilder).splitterClass

proc onSplitterChildShown(sp: Splitter) =
  var children = sp.childComponents
  for c in children:
    if c.hidden:
      if c of SizerGripper: c.show()
      break
  children.reverse()
  for c in children:
    if c.hidden:
      if c of SizerGripper: c.show()
      break

proc onSplitterChildHidden(sp: Splitter) =
  var children = sp.childComponents
  for c in children:
    if not c.hidden:
      if c of SizerGripper: c.hide()
      break
  children.reverse()
  for c in children:
    if not c.hidden:
      if c of SizerGripper: c.hide()
      break

method addComponent*(self: SplitterBuilder, child: Component): Component =
  let sp = Splitter(self.component)
  if sp.childComponents.len > 0 and not child.hasClass(self.splitterClass):
    let gripper = newSizerGripper()
    gripper.id = self.splitterClass
    gripper.addClass(self.splitterClass)
    discard sp.addComponent(gripper)
    if not sp.splitterEvents.isNil:
      sp.splitterEvents.unregister()
      sp.splitterEvents.register()
  if not child.hasClass(self.splitterClass):
    child.registerEvent(EventShown, proc(e: UIEvent) = onSplitterChildShown(sp))
    child.registerEvent(EventHidden, proc(e: UIEvent) = onSplitterChildHidden(sp))
  if child.hidden: onSplitterChildHidden(sp)
  nil

proc setupSplitter*(self: Splitter, splitterClass: string, events: SplitterEvents, typeNames: varargs[string]) =
  self.compositeBuilderFactory = proc(c: Component): CompositeBuilder = SplitterBuilder(component: c, splitterClass: splitterClass)
  self.initComponent(typeNames)
  self.addTypeClasses(typeNames)
  Box(self).registerBoxBehaviours()
  events.splitter = self
  events.target = self
  self.splitterEvents = events
  events.register()

proc minWidthOf*(c: Component): float =
  if c.isNil or c.style.isNil or c.style.minWidth.isNone: 0.0 else: c.style.minWidth.get()
proc maxWidthOf*(c: Component): Option[float] =
  if c.isNil or c.style.isNil: none(float) else: c.style.maxWidth
proc minHeightOf*(c: Component): float =
  if c.isNil or c.style.isNil or c.style.minHeight.isNone: 0.0 else: c.style.minHeight.get()
proc maxHeightOf*(c: Component): Option[float] =
  if c.isNil or c.style.isNil: none(float) else: c.style.maxHeight

proc newSplitter*(): Splitter =
  result = Splitter()
  result.setupSplitter("splitter-gripper", SplitterEvents(), "Splitter", "Box")
