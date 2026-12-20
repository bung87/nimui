## High-level logical action abstractions.
##
## Logical actions detach user intent from direct hardware inputs. For instance,
## a `Press` action represents triggering a target component regardless of whether
## the origin was a primary mouse click, keyboard Space/Enter, or gamepad button.

import std/strutils

type
  ActionType* {.pure.} = enum
    Press = "actionPress"
    Left = "actionLeft"
    Right = "actionRight"
    Up = "actionUp"
    Down = "actionDown"
    Next = "actionNext"
    Previous = "actionPrevious"
    Back = "actionBack"
    Ok = "actionOK"
    Confirm = "actionConfirm"
    Cancel = "actionCancel"

proc parseActionType*(value: string): ActionType =
  case value.toLowerAscii()
  of "actionpress", "press": ActionType.Press
  of "actionleft", "left": ActionType.Left
  of "actionright", "right": ActionType.Right
  of "actionup", "up": ActionType.Up
  of "actiondown", "down": ActionType.Down
  of "actionnext", "next": ActionType.Next
  of "actionprevious", "previous": ActionType.Previous
  of "actionback", "back": ActionType.Back
  of "actionok", "ok": ActionType.Ok
  of "actionconfirm", "confirm": ActionType.Confirm
  of "actioncancel", "cancel": ActionType.Cancel
  else:
    raise newException(ValueError, "Invalid action type: " & value)
