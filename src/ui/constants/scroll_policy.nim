## Controls scroll bar display and interaction behavior.

import std/strutils

type
  ScrollPolicy* {.pure.} = enum
    Auto = "auto"
    Always = "always"
    Never = "never"

proc parseScrollPolicy*(value: string): ScrollPolicy =
  ## Parses a string into a ScrollPolicy enum (case-insensitive).
  case value.toLowerAscii()
  of "auto": ScrollPolicy.Auto
  of "always": ScrollPolicy.Always
  of "never": ScrollPolicy.Never
  else:
    raise newException(ValueError, "Invalid scroll policy: " & value)

proc tryParseScrollPolicy*(value: string, outVal: var ScrollPolicy): bool =
  case value.toLowerAscii()
  of "auto":
    outVal = ScrollPolicy.Auto
    true
  of "always":
    outVal = ScrollPolicy.Always
    true
  of "never":
    outVal = ScrollPolicy.Never
    true
  else:
    false
