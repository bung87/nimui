## Defines horizontal alignment options for component layout and text positioning.

import std/strutils

type
  HorizontalAlign* {.pure.} = enum
    Left = "left"
    Center = "center"
    Right = "right"

proc parseHorizontalAlign*(value: string): HorizontalAlign =
  ## Parses a string value into a HorizontalAlign enum (case-insensitive).
  case value.toLowerAscii()
  of "left": HorizontalAlign.Left
  of "center": HorizontalAlign.Center
  of "right": HorizontalAlign.Right
  else:
    raise newException(ValueError, "Invalid horizontal alignment: " & value)

proc tryParseHorizontalAlign*(value: string, outVal: var HorizontalAlign): bool =
  ## Attempts to parse a string into HorizontalAlign. Returns false on failure.
  case value.toLowerAscii()
  of "left":
    outVal = HorizontalAlign.Left
    true
  of "center":
    outVal = HorizontalAlign.Center
    true
  of "right":
    outVal = HorizontalAlign.Right
    true
  else:
    false
