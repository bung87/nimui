## Screen surface container managing root components, coordinate mapping, and hit-testing.

import std/options
import ../geom/rectangle
import ../util/variant
import ../core/component
export component
import ../backend/screen_base
import ../backend/toolkit_options
import ../events/ui_event
import ../events/mouse_event
import ../events/event_type
import ../util/event_map
import ../validation/invalidation_flags
import ../call_later
export screen_base

type
  Screen* = ref object of ScreenBase
    currentMouseX*: Option[float]
    currentMouseY*: Option[float]
    eventMap: EventMap
    pausedEvents: seq[string]

var gScreenInstance: Screen = nil

proc instance*(): Screen =
  if gScreenInstance.isNil:
    gScreenInstance = Screen(
      rootComponents: @[],
      options: newToolkitOptions(),
      title: "UI Screen",
      width: 800.0,
      height: 600.0,
      dpi: 96.0,
      currentMouseX: none(float),
      currentMouseY: none(float),
      eventMap: newEventMap(),
      pausedEvents: @[]
    )
    # Register internal mouse move tracker
    discard gScreenInstance.eventMap.add(EventMouseMove, proc(e: MouseEvent) =
      gScreenInstance.currentMouseX = some(e.screenX)
      gScreenInstance.currentMouseY = some(e.screenY)
    )
  gScreenInstance

proc resizeRootComponent*(self: Screen, c: Component) =
  var cx = none(float)
  var cy = none(float)
  if c.percentWidth().isSome and c.percentWidth().get() > 0:
    cx = some((self.width * c.percentWidth().get()) / 100)
  if c.percentHeight().isSome and c.percentHeight().get() > 0:
    cy = some((self.height * c.percentHeight().get()) / 100)
  c.resizeComponent(cx, cy)

proc resizeRootComponents*(self: Screen) =
  for c in self.rootComponents: self.resizeRootComponent(c)

proc refreshStyleComponent(c: Component) =
  for child in c.childComponents:
    child.invalidateComponentStyle()
    child.invalidateComponentDisplay()
    refreshStyleComponent(child)

proc refreshStyleRootComponents*(self: Screen) =
  for c in self.rootComponents: refreshStyleComponent(c)

proc invalidateAll*(self: Screen, flag: InvalidationFlag = InvalidationFlag.All) =
  for c in self.rootComponents: c.invalidateComponent(flag, true)

proc addComponent*(self: Screen, component: Component): Component =
  if component.isNil: return nil
  let wasReady = component.isReady
  if component notin self.rootComponents:
    self.rootComponents.add(component)
  self.resizeRootComponent(component)

  component.ready()

  if wasReady and not component.hidden:
    component.dispatch(newUIEvent(EventShown))

  component

proc removeComponent*(self: Screen, component: Component, dispose: bool = true, invalidate: bool = true): Component =
  if component.isNil: return nil
  let idx = self.rootComponents.find(component)
  if idx != -1:
    self.rootComponents.delete(idx)
    component.depth = -1

    if dispose:
      component.disposeComponent()
    else:
      component.dispatch(newUIEvent(EventHidden))
      component.removeClass(":hover", invalidate = false)
  component

proc containsComponent*(self: Screen, child: Component): bool =
  child in self.rootComponents

proc setComponentIndex*(self: Screen, child: Component, index: int): Component =
  let curIdx = self.rootComponents.find(child)
  if curIdx != -1 and curIdx != index and index >= 0 and index <= self.rootComponents.len:
    self.rootComponents.delete(curIdx)
    self.rootComponents.insert(child, index)
  child

proc moveComponentToFront*(self: Screen, child: Component) =
  if child in self.rootComponents:
    discard self.setComponentIndex(child, self.rootComponents.len - 1)

proc findComponent*[T: Component](self: Screen, criteria: string = ""): T =
  for root in self.rootComponents:
    let found = findComponent[T](root, criteria)
    if not found.isNil: return found
  nil

proc findComponentsUnderPoint*(self: Screen, screenX, screenY: float): seq[Component] =
  var found: seq[Component] = @[]
  for root in self.rootComponents:
    if root.hitTest(screenX, screenY):
      found.add(root)
      root.walkComponents(proc(child: Component): bool =
        if child.hitTest(screenX, screenY):
          found.add(child)
        true
      )
  return found

proc hasComponentUnderPoint*(self: Screen, screenX, screenY: float): bool =
  self.findComponentsUnderPoint(screenX, screenY).len > 0

proc findSolidComponentUnderPoint*(self: Screen, screenX, screenY: float): seq[Component] =
  result = @[]
  for c in self.findComponentsUnderPoint(screenX, screenY):
    if not c.style.isNil and (c.style.backgroundColor.isSome or not c.style.backgroundImage.isNull):
      result.add(c)

proc hasSolidComponentUnderPoint*(self: Screen, screenX, screenY: float): bool =
  self.findSolidComponentUnderPoint(screenX, screenY).len > 0

proc registerEvent*[T: UIEvent](self: Screen, `type`: EventType[T], listener: proc(e: T) {.closure.}, priority: int = 0) =
  discard self.eventMap.add(`type`, listener, priority)

proc unregisterEvent*[T: UIEvent](self: Screen, `type`: EventType[T], listener: proc(e: T) {.closure.}) =
  discard self.eventMap.remove(`type`, listener)

proc hasEvent*[T: UIEvent](self: Screen, `type`: EventType[T]): bool =
  self.eventMap.listenerCount(`type`) > 0

proc hasEvent*[T: UIEvent](self: Screen, `type`: EventType[T], listener: proc(e: T) {.closure.}): bool =
  ## listener-aware variant (Haxe: hasEvent(type, listener))
  self.eventMap.has(`type`, listener)

proc dispatch*[T: UIEvent](self: Screen, event: T) =
  if self.pausedEvents.contains(event.`type`): return
  self.eventMap.invoke(EventType[T](event.`type`), event)

proc pauseEvent*(self: Screen, `type`: string) =
  if `type` notin self.pausedEvents:
    self.pausedEvents.add(`type`)

proc resumeEvent*(self: Screen, `type`: string, nextFrame: bool = false) =
  if nextFrame:
    callLater(proc() = self.resumeEvent(`type`, false))
  else:
    let idx = self.pausedEvents.find(`type`)
    if idx != -1: self.pausedEvents.delete(idx)

proc setInstance*(s: Screen) =
  ## multi-window: the SDL platform swaps the per-window singletons (screen, focus, tooltips, ...) when it switches window
  gScreenInstance = s
