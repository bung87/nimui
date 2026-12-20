## Playback direction sequence for animated transitions.

import std/strutils

type
  AnimationDirection* {.pure.} = enum
    ## The animation is played forwards.
    Normal = "normal"
    ## The animation is played backwards in reverse.
    Reverse = "reverse"
    ## The animation plays forwards first, then backwards.
    Alternate = "alternate"
    ## The animation plays backwards first, then forwards.
    AlternateReverse = "alternate-reverse"

proc parseAnimationDirection*(value: string): AnimationDirection =
  case value.toLowerAscii()
  of "normal": AnimationDirection.Normal
  of "reverse": AnimationDirection.Reverse
  of "alternate": AnimationDirection.Alternate
  of "alternate-reverse", "alternatereverse": AnimationDirection.AlternateReverse
  else:
    raise newException(ValueError, "Invalid animation direction: " & value)
