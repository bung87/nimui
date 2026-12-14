## Keyboard input adapter translating raw keycodes into high-level logical Actions.

import std/tables
import ../core/interfaces
import ../core/screen
import ../backend/platform_base
import ../actions/action_type
import ../events/keyboard_event
import ./action_manager
export interfaces

type
  KeyboardActionInputSource* = ref object of IActionInputSource
    started: bool
    downKeys: Table[int, bool]

proc newKeyboardActionInputSource*(): KeyboardActionInputSource =
  KeyboardActionInputSource(started: false, downKeys: initTable[int, bool]())

method start*(self: KeyboardActionInputSource) =
  if self.started: return
  self.started = true

  screen.instance().registerEvent(EventKeyDown, proc(e: KeyboardEvent) =
    if self.downKeys.hasKey(e.keyCode): return
    self.downKeys[e.keyCode] = true

    case e.keyCode
    of KeyCodeSpace: action_manager.instance().actionStart(ActionType.Press, self)
    of KeyCodeLeft: action_manager.instance().actionStart(ActionType.Left, self)
    of KeyCodeRight: action_manager.instance().actionStart(ActionType.Right, self)
    of KeyCodeUp: action_manager.instance().actionStart(ActionType.Up, self)
    of KeyCodeDown: action_manager.instance().actionStart(ActionType.Down, self)
    of KeyCodeEscape: action_manager.instance().actionStart(ActionType.Back, self)
    of KeyCodeEnter: action_manager.instance().actionStart(ActionType.Confirm, self)
    else: discard
  )

  screen.instance().registerEvent(EventKeyUp, proc(e: KeyboardEvent) =
    if not self.downKeys.hasKey(e.keyCode): return
    self.downKeys.del(e.keyCode)

    case e.keyCode
    of KeyCodeSpace: action_manager.instance().actionEnd(ActionType.Press, self)
    of KeyCodeLeft: action_manager.instance().actionEnd(ActionType.Left, self)
    of KeyCodeRight: action_manager.instance().actionEnd(ActionType.Right, self)
    of KeyCodeUp: action_manager.instance().actionEnd(ActionType.Up, self)
    of KeyCodeDown: action_manager.instance().actionEnd(ActionType.Down, self)
    of KeyCodeEscape: action_manager.instance().actionEnd(ActionType.Back, self)
    of KeyCodeEnter: action_manager.instance().actionEnd(ActionType.Confirm, self)
    else: discard
  )
