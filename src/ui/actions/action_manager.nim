## Logical action dispatch engine decoupling hardware events from UI actions with repeat timers.

import std/tables
import ../actions/action_type
import ../core/interfaces
import ../core/interactive_component
import ../events/action_event
import ../events/event_type
import ../focus/focus_manager
import ../util/event_map
import ../util/timer

type
  NavigationMethod* {.pure.} = enum
    Desktop = "navigationDesktop"
    DPad = "navigationDPad"

  RepeatActionInfo = object
    action*: ActionType
    timer*: Timer

  ActionManager* = ref object
    navigationMethod*: NavigationMethod
    events: EventMap
    inputSources: seq[IActionInputSource]
    repeatActions: Table[ActionType, RepeatActionInfo]

var gActionManagerInstance: ActionManager = nil

proc instance*(): ActionManager =
  if gActionManagerInstance.isNil:
    gActionManagerInstance = ActionManager(
      navigationMethod: NavigationMethod.Desktop,
      events: newEventMap(),
      inputSources: @[],
      repeatActions: initTable[ActionType, RepeatActionInfo]()
    )
  gActionManagerInstance

proc registerEvent*[T: UIEvent](self: ActionManager, `type`: EventType[T], listener: proc(e: T) {.closure.}, priority: int = 0) =
  discard self.events.add(`type`, listener, priority)

proc unregisterEvent*[T: UIEvent](self: ActionManager, `type`: EventType[T], listener: proc(e: T) {.closure.}) =
  discard self.events.remove(`type`, listener)

proc dispatch*(self: ActionManager, event: ActionEvent) =
  self.events.invoke(eventType[ActionEvent](event.`type`), event)

proc registerInputSource*(self: ActionManager, source: IActionInputSource) =
  source.start()
  self.inputSources.add(source)

proc actionStart*(self: ActionManager, action: ActionType, source: IActionInputSource = nil) =
  let curFocus = focus_manager.instance().focus
  if curFocus.isNil or not (curFocus of InteractiveComponent):
    return

  let ic = InteractiveComponent(curFocus)
  var ev = newActionEvent(EventActionStart, action)
  ic.dispatch(ev)

  if not ev.canceled:
    self.dispatch(newActionEvent(EventActionStart, action))

  if ev.repeater:
    if self.repeatActions.hasKey(action):
      self.repeatActions[action].timer.stop()
      self.repeatActions.del(action)

    let t = newTimer(ic.actionRepeatInterval, proc() =
      self.actionStart(action, source)
    )
    self.repeatActions[action] = RepeatActionInfo(action: action, timer: t)

proc actionEnd*(self: ActionManager, action: ActionType, source: IActionInputSource = nil) =
  let curFocus = focus_manager.instance().focus
  if not curFocus.isNil and curFocus of InteractiveComponent:
    let ic = InteractiveComponent(curFocus)
    var ev = newActionEvent(EventActionEnd, action)
    ic.dispatch(ev)
    if not ev.canceled:
      self.dispatch(newActionEvent(EventActionEnd, action))

  if self.repeatActions.hasKey(action):
    self.repeatActions[action].timer.stop()
    self.repeatActions.del(action)
