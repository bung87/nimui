## Image and viewport scaling modes.

import std/strutils

type
  ScaleMode* {.pure.} = enum
    None = "none"
    Fill = "fill"
    FitInside = "fitinside"
    FitOutside = "fitoutside"
    FitWidth = "fitwidth"
    FitHeight = "fitheight"

proc parseScaleMode*(value: string): ScaleMode =
  ## Parses a string into ScaleMode (case-insensitive, ignores hyphen/underscore).
  let normalized = value.toLowerAscii().replace("-", "").replace("_", "")
  case normalized
  of "none": ScaleMode.None
  of "fill": ScaleMode.Fill
  of "fitinside": ScaleMode.FitInside
  of "fitoutside": ScaleMode.FitOutside
  of "fitwidth": ScaleMode.FitWidth
  of "fitheight": ScaleMode.FitHeight
  else:
    raise newException(ValueError, "Invalid scale mode: " & value)

proc tryParseScaleMode*(value: string, outVal: var ScaleMode): bool =
  let normalized = value.toLowerAscii().replace("-", "").replace("_", "")
  case normalized
  of "none":
    outVal = ScaleMode.None
    true
  of "fill":
    outVal = ScaleMode.Fill
    true
  of "fitinside":
    outVal = ScaleMode.FitInside
    true
  of "fitoutside":
    outVal = ScaleMode.FitOutside
    true
  of "fitwidth":
    outVal = ScaleMode.FitWidth
    true
  of "fitheight":
    outVal = ScaleMode.FitHeight
    true
  else:
    false
