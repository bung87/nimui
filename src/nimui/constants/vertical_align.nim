## Defines vertical alignment options for component layout and text positioning.

import std/strutils

type
  VerticalAlign* {.pure.} = enum
    Top = "top"
    Center = "center"
    Bottom = "bottom"

proc parseVerticalAlign*(value: string): VerticalAlign =
  ## Parses a string value into a VerticalAlign enum (case-insensitive).
  case value.toLowerAscii()
  of "top": VerticalAlign.Top
  of "center": VerticalAlign.Center
  of "bottom": VerticalAlign.Bottom
  else:
    raise newException(ValueError, "Invalid vertical alignment: " & value)

proc tryParseVerticalAlign*(value: string, outVal: var VerticalAlign): bool =
  ## Attempts to parse a string into VerticalAlign. Returns false on failure.
  case value.toLowerAscii()
  of "top":
    outVal = VerticalAlign.Top
    true
  of "center":
    outVal = VerticalAlign.Center
    true
  of "bottom":
    outVal = VerticalAlign.Bottom
    true
  else:
    false
