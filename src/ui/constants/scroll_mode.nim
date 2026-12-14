## Defines scroll interaction physics and mechanics.

import std/strutils

type
  ScrollMode* {.pure.} = enum
    Default = "default"
    Normal = "normal"
    Drag = "drag"
    Inertial = "inertial"
    Hybrid = "hybrid"
    Native = "native"

proc parseScrollMode*(value: string): ScrollMode =
  case value.toLowerAscii()
  of "default": ScrollMode.Default
  of "normal": ScrollMode.Normal
  of "drag": ScrollMode.Drag
  of "inertial": ScrollMode.Inertial
  of "hybrid": ScrollMode.Hybrid
  of "native": ScrollMode.Native
  else:
    raise newException(ValueError, "Invalid scroll mode: " & value)

proc tryParseScrollMode*(value: string, outVal: var ScrollMode): bool =
  case value.toLowerAscii()
  of "default":
    outVal = ScrollMode.Default
    true
  of "normal":
    outVal = ScrollMode.Normal
    true
  of "drag":
    outVal = ScrollMode.Drag
    true
  of "inertial":
    outVal = ScrollMode.Inertial
    true
  of "hybrid":
    outVal = ScrollMode.Hybrid
    true
  of "native":
    outVal = ScrollMode.Native
    true
  else:
    false
