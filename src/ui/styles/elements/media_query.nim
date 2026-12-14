## Media query evaluator checking screen bounds, aspect ratios, and orientations.

import std/[strutils, options]
import ../../backend/screen_base
import ./directive
import ../value
import ../value_tools

type
  MediaQuery* = ref object
    directives*: seq[Directive]
    styleSheet*: RootRef

proc newMediaQuery*(directives: seq[Directive], styleSheet: RootRef): MediaQuery =
  MediaQuery(directives: directives, styleSheet: styleSheet)

proc relevant*(self: MediaQuery, screen: ScreenBase): bool =
  if screen.isNil: return true
  for d in self.directives:
    case d.directive
    of "min-width":
      let opt = calcDimension(d.value)
      if opt.isSome and screen.width < opt.get(): return false
    of "max-width":
      let opt = calcDimension(d.value)
      if opt.isSome and screen.width >= opt.get(): return false
    of "min-height":
      let opt = calcDimension(d.value)
      if opt.isSome and screen.height < opt.get(): return false
    of "max-height":
      let opt = calcDimension(d.value)
      if opt.isSome and screen.height >= opt.get(): return false
    of "orientation":
      let val = d.value.stringValue()
      if val == "landscape" and screen.width <= screen.height: return false
      if val == "portrait" and screen.height <= screen.width: return false
    else: discard
  true
