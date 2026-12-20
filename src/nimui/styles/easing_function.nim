## Easing transitions for CSS and animation interpolation.

import std/strutils

type
  EasingFunction* {.pure.} = enum
    Linear = "linear"
    Ease = "ease"
    EaseIn = "easeIn"
    EaseOut = "easeOut"
    EaseInOut = "easeInOut"

proc parseEasingFunction*(val: string): EasingFunction =
  case val.toLowerAscii()
  of "linear": EasingFunction.Linear
  of "ease": EasingFunction.Ease
  of "easein", "ease-in": EasingFunction.EaseIn
  of "easeout", "ease-out": EasingFunction.EaseOut
  of "easeinout", "ease-in-out": EasingFunction.EaseInOut
  else:
    raise newException(ValueError, "Unknown easing function: " & val)

proc tryParseEasingFunction*(val: string, outVal: var EasingFunction): bool =
  case val.toLowerAscii()
  of "linear":
    outVal = EasingFunction.Linear; true
  of "ease":
    outVal = EasingFunction.Ease; true
  of "easein", "ease-in":
    outVal = EasingFunction.EaseIn; true
  of "easeout", "ease-out":
    outVal = EasingFunction.EaseOut; true
  of "easeinout", "ease-in-out":
    outVal = EasingFunction.EaseInOut; true
  else:
    false
