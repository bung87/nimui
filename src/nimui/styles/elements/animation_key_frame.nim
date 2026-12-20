## Single keyframe timestamp and directive block in an animation sequence.

import ../value
import ./directive

type
  AnimationKeyFrame* = ref object
    time*: Value
    directives*: seq[Directive]

proc newAnimationKeyFrame*(): AnimationKeyFrame =
  AnimationKeyFrame(directives: @[])

proc set*(self: AnimationKeyFrame, directive: Directive) =
  for d in self.directives:
    if d.directive == directive.directive:
      d.value = directive.value
      return
  self.directives.add(directive)

proc find*(self: AnimationKeyFrame, id: string): Directive =
  for d in self.directives:
    if d.directive == id:
      return d
  nil

proc clear*(self: AnimationKeyFrame) {.inline.} =
  self.directives.setLen(0)
