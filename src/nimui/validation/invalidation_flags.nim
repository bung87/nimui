## Bitset flags indicating which component rendering or layout phases require recalculation.
##
## In Nim, this is represented as a compact, bit-backed set (`set[InvalidationFlag]`).

import std/strutils

type
  InvalidationFlag* {.pure.} = enum
    All = "all"
    Data = "data"
    Display = "display"
    ImageDisplay = "imageDisplay"
    Index = "index"
    Layout = "layout"
    Measure = "measure"
    Position = "position"
    Scroll = "scroll"
    Style = "style"
    TextDisplay = "textDisplay"
    TextInput = "textInput"

  InvalidationFlags* = set[InvalidationFlag]

const
  InvalidationNone*: InvalidationFlags = {}
  InvalidationAll*: InvalidationFlags = {low(InvalidationFlag)..high(InvalidationFlag)}

proc parseInvalidationFlag*(value: string): InvalidationFlag =
  case value.toLowerAscii()
  of "data": InvalidationFlag.Data
  of "display": InvalidationFlag.Display
  of "imagedisplay": InvalidationFlag.ImageDisplay
  of "index": InvalidationFlag.Index
  of "layout": InvalidationFlag.Layout
  of "measure": InvalidationFlag.Measure
  of "position": InvalidationFlag.Position
  of "scroll": InvalidationFlag.Scroll
  of "style": InvalidationFlag.Style
  of "textdisplay": InvalidationFlag.TextDisplay
  of "textinput": InvalidationFlag.TextInput
  else:
    raise newException(ValueError, "Invalid invalidation flag: " & value)

proc parseInvalidationFlags*(value: string): InvalidationFlags =
  ## Parses a single flag or "all" into a flag set.
  if value.toLowerAscii() == "all":
    return InvalidationAll
  {parseInvalidationFlag(value)}
