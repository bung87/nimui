## Physical and pointer button identifiers.

import std/strutils

type
  MouseButton* {.pure.} = enum
    Left = "left"
    Middle = "middle"
    Right = "right"

proc parseMouseButton*(value: string): MouseButton =
  ## Parses a string value into a MouseButton enum (case-insensitive).
  case value.toLowerAscii()
  of "left": MouseButton.Left
  of "middle": MouseButton.Middle
  of "right": MouseButton.Right
  else:
    raise newException(ValueError, "Invalid mouse button: " & value)

proc tryParseMouseButton*(value: string, outVal: var MouseButton): bool =
  case value.toLowerAscii()
  of "left":
    outVal = MouseButton.Left
    true
  of "middle":
    outVal = MouseButton.Middle
    true
  of "right":
    outVal = MouseButton.Right
    true
  else:
    false
