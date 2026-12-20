## Defines style persistence behavior before and after animation execution.

import std/strutils

type
  AnimationFillMode* {.pure.} = enum
    ## Animation will not apply style values outside execution time.
    None = "none"
    ## The target retains style values applied by the final keyframe.
    Forwards = "forwards"
    ## The target applies style values from the first keyframe during delay.
    Backwards = "backwards"
    ## Animation rules for both forwards and backwards are applied.
    Both = "both"

proc parseAnimationFillMode*(value: string): AnimationFillMode =
  case value.toLowerAscii()
  of "none": AnimationFillMode.None
  of "forwards": AnimationFillMode.Forwards
  of "backwards": AnimationFillMode.Backwards
  of "both": AnimationFillMode.Both
  else:
    raise newException(ValueError, "Invalid animation fill mode: " & value)
