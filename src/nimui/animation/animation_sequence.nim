## Runs several AnimationBuilders in parallel and reports when all are done
## (port of haxe.ui.animation.AnimationSequence).

import ./animation_builder
export animation_builder

type
  AnimationSequence* = ref object
    onComplete*: proc() {.closure.}
    builders*: seq[AnimationBuilder]
    activeCount: int

proc newAnimationSequence*(): AnimationSequence = AnimationSequence(builders: @[])

proc add*(self: AnimationSequence, builder: AnimationBuilder) =
  if builder.isNil: return
  self.builders.add builder

proc play*(self: AnimationSequence) =
  if self.builders.len == 0:
    if not self.onComplete.isNil: self.onComplete()
    return
  self.activeCount = self.builders.len
  let selfRef = self
  for builder in self.builders:
    builder.onComplete = proc() =
      dec selfRef.activeCount
      if selfRef.activeCount == 0 and not selfRef.onComplete.isNil: selfRef.onComplete()
  for builder in self.builders: builder.play()
