## Fluent animation construction API supporting shake, flash, color, and coordinate keyframes.

import std/algorithm
import ../core/component
export component
import ../util/color
import ../styles/value
import ../styles/dimension
import ../styles/easing_function
import ../styles/elements/directive
import ../styles/elements/animation_key_frame
import ../styles/elements/animation_key_frames
import ../styles/animation/animation
import ../styles/style

type
  AnimationBuilder* = ref object
    keyFrames*: seq[AnimationKeyFrame]
    target*: Component
    duration*: float
    easing*: EasingFunction
    onComplete*: proc() {.closure.}

proc newAnimationBuilder*(target: Component = nil, duration: float = 0.2, easing: EasingFunction = EasingFunction.Linear): AnimationBuilder =
  AnimationBuilder(
    keyFrames: @[],
    target: target,
    duration: duration,
    easing: easing
  )

proc setPosition*(self: AnimationBuilder, timePercent: float, propertyName: string, value: float, absolute: bool = false): AnimationBuilder =
  var kf: AnimationKeyFrame = nil
  for f in self.keyFrames:
    if f.time.kind == vkDimension and f.time.dimVal.kind == dimPercent and f.time.dimVal.value == timePercent:
      kf = f
      break

  if kf.isNil:
    kf = newAnimationKeyFrame()
    kf.time = valDimension(dimPercent(timePercent))
    self.keyFrames.add(kf)

  let finalVal = if absolute or self.target.isNil: value else:
    (if propertyName == "left": self.target.screenLeft() + value else: self.target.screenTop() + value)

  kf.directives.add(newDirective(propertyName, valDimension(dimPx(finalVal))))
  self

proc setColor*(self: AnimationBuilder, timePercent: float, propertyName: string, value: Color): AnimationBuilder =
  var kf: AnimationKeyFrame = nil
  for f in self.keyFrames:
    if f.time.kind == vkDimension and f.time.dimVal.kind == dimPercent and f.time.dimVal.value == timePercent:
      kf = f
      break

  if kf.isNil:
    kf = newAnimationKeyFrame()
    kf.time = valDimension(dimPercent(timePercent))
    self.keyFrames.add(kf)

  kf.directives.add(newDirective(propertyName, valColor(value.toInt())))
  self

proc shake*(self: AnimationBuilder, direction: string = "horizontal"): AnimationBuilder =
  if direction == "horizontal" or direction == "both":
    discard self.setPosition(0.0, "left", 0.0)
    discard self.setPosition(20.0, "left", -5.0)
    discard self.setPosition(40.0, "left", 5.0)
    discard self.setPosition(60.0, "left", -3.0)
    discard self.setPosition(80.0, "left", 3.0)
    discard self.setPosition(100.0, "left", 0.0)
  if direction == "vertical" or direction == "both":
    discard self.setPosition(0.0, "top", 0.0)
    discard self.setPosition(20.0, "top", -5.0)
    discard self.setPosition(40.0, "top", 5.0)
    discard self.setPosition(60.0, "top", -3.0)
    discard self.setPosition(80.0, "top", 3.0)
    discard self.setPosition(100.0, "top", 0.0)
  self

proc flash*(self: AnimationBuilder, color: Color = Color(0xffdddd)): AnimationBuilder =
  discard self.setColor(20.0, "backgroundColor", color)
  discard self.setColor(80.0, "backgroundColor", color)
  discard self.setColor(100.0, "backgroundColor", Color(0xffffff))
  self

proc play*(self: AnimationBuilder) =
  if self.keyFrames.len == 0 or self.target.isNil:
    if not self.onComplete.isNil: self.onComplete()
    return

  let frames = newAnimationKeyFrames("builder", self.keyFrames)
  let opts = newAnimationOptions()
  opts.duration = self.duration
  opts.easingFunction = self.easing
  let anim = createWithKeyFrames(frames, self.target, opts)
  anim.run(self.onComplete)
