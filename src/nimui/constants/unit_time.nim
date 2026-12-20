## Temporal units used in style specifications and animations.

import std/strutils

type
  UnitTime* {.pure.} = enum
    Seconds = "s"
    Milliseconds = "ms"

proc parseUnitTime*(value: string): UnitTime =
  case value.toLowerAscii()
  of "s", "sec", "seconds": UnitTime.Seconds
  of "ms", "msec", "milliseconds": UnitTime.Milliseconds
  else:
    raise newException(ValueError, "Invalid unit time: " & value)
