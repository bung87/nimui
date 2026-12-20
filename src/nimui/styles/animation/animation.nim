## Animation lifecycle coordinator executing keyframe sequences with repeats, reversals and state restore.
## Faithful port of haxe.ui.styles.animation.Animation.

import std/[tables, options]
import ../../core/component_base
import ../../constants/animation_direction
import ../../constants/animation_fill_mode
import ../easing_function
import ../elements/animation_key_frames
import ../elements/directive
import ../style
import ../value
import ../dimension
import ./key_frame
import ./util/actuator

type
  Animation* = ref object of RootObj
    name*: string
    target*: Component
    delay*: float
    direction*: AnimationDirection
    duration*: float
    easingFunction*: EasingFunction
    fillMode*: AnimationFillMode
    iterationCount*: int
    running*: bool
    currentKeyFrameIndex: int
    currentIterationCount: int
    initialized: bool
    keyframes*: seq[KeyFrame]
    initialFloats: Table[string, float]
    initialColors: Table[string, int]

const
  DefaultDuration* = 0.0
  DefaultDelay* = 0.0
  DefaultIterationCount* = 1

proc keyframeCount*(self: Animation): int {.inline.} = self.keyframes.len

proc currentKeyFrame*(self: Animation): KeyFrame =
  if self.currentKeyFrameIndex >= 0 and self.currentKeyFrameIndex < self.keyframes.len:
    self.keyframes[self.currentKeyFrameIndex]
  else: nil

proc reverseEasing(e: EasingFunction): EasingFunction =
  case e
  of EasingFunction.EaseOut: EasingFunction.EaseIn
  of EasingFunction.EaseIn: EasingFunction.EaseOut
  else: e

proc reverseCurrentKeyframes(self: Animation) =
  var rev: seq[KeyFrame]
  for i in countdown(self.keyframes.len - 1, 0): rev.add self.keyframes[i]
  self.keyframes = rev
  let f = reverseEasing(self.easingFunction)
  for k in self.keyframes: k.easingFunction = f

proc addAlternateKeyframes(self: Animation) =
  var i = self.keyframes.len
  while true:
    dec i
    if i < 0: break
    let k = self.keyframes[i]
    let nk = newKeyFrame()
    nk.time = 1.0 - k.time
    nk.easingFunction = reverseEasing(k.easingFunction)
    nk.directives = k.directives
    self.keyframes.add nk

proc shouldRestoreState(self: Animation): bool =
  self.fillMode == AnimationFillMode.None or
  (self.fillMode == AnimationFillMode.Forwards and self.direction != AnimationDirection.Normal and
   self.direction != AnimationDirection.Alternate) or
  (self.fillMode == AnimationFillMode.Backwards and self.direction != AnimationDirection.Reverse and
   self.direction != AnimationDirection.AlternateReverse)

proc saveState(self: Animation) =
  if not self.shouldRestoreState(): return
  for kf in self.keyframes:
    for d in kf.directives:
      let prop = cssToComponentProperty(d.directive)
      if d.value.kind == vkColor:
        if not self.initialColors.hasKey(prop):
          let c = getTargetColor(self.target, prop)
          if c.isSome: self.initialColors[prop] = c.get()
      else:
        let pp = if d.value.kind == vkDimension and d.value.dimVal.kind == dimPercent: "percent" & prop else: prop
        if not self.initialFloats.hasKey(pp):
          let f = getTargetProperty(self.target, pp)
          if f.isSome: self.initialFloats[pp] = f.get()

proc restoreState(self: Animation) =
  if not self.shouldRestoreState(): return
  for k, v in self.initialFloats: setTargetProperty(self.target, k, v)
  for k, v in self.initialColors: setTargetColor(self.target, k, v)
  self.initialFloats.clear()
  self.initialColors.clear()

proc initialize(self: Animation) =
  case self.direction
  of AnimationDirection.Normal: discard
  of AnimationDirection.Reverse: self.reverseCurrentKeyframes()
  of AnimationDirection.Alternate: self.addAlternateKeyframes()
  of AnimationDirection.AlternateReverse:
    self.reverseCurrentKeyframes(); self.addAlternateKeyframes()
  var currentTime = 0.0
  for k in self.keyframes:
    if self.direction in {AnimationDirection.Reverse, AnimationDirection.AlternateReverse}:
      k.time = 1.0 - k.time
    k.time = self.duration * k.time - currentTime
    currentTime += k.time
  if self.delay > 0:
    let k = newKeyFrame()
    k.time = self.delay
    k.easingFunction = self.easingFunction
    self.keyframes.insert(k, 0)
  elif self.delay < 0:
    currentTime = 0
    var last: KeyFrame = nil
    while self.keyframes.len > 0:
      let k = self.keyframes[0]
      currentTime -= k.time
      if currentTime >= self.delay:
        last = k
        self.keyframes.delete(0)
      else:
        k.delay = -(currentTime - self.delay + k.time)
        if not last.isNil:
          last.time = 0
          self.keyframes.insert(last, 0)
        break
  self.initialized = true

proc runNextKeyframe(self: Animation, onFinish: proc() {.closure.}) =
  if not self.running: return
  inc self.currentKeyFrameIndex
  if self.currentKeyFrameIndex >= self.keyframes.len:
    self.currentKeyFrameIndex = -1
    self.restoreState()
    inc self.currentIterationCount
    if self.iterationCount == -1 or self.currentIterationCount < self.iterationCount:
      self.saveState()
      self.runNextKeyframe(onFinish)
    else:
      self.running = false
      if not onFinish.isNil: onFinish()
    return
  let kf = self.currentKeyFrame()
  kf.run(self.target, proc() = self.runNextKeyframe(onFinish))

proc run*(self: Animation, onFinish: proc() {.closure.} = nil) =
  if self.keyframeCount == 0 or self.running: return
  if not self.initialized: self.initialize()
  self.currentKeyFrameIndex = -1
  self.currentIterationCount = 0
  self.running = true
  self.saveState()
  self.runNextKeyframe(onFinish)

proc stop*(self: Animation) =
  if not self.running: return
  self.running = false
  let cur = self.currentKeyFrame()
  if not cur.isNil:
    cur.stop()
    self.currentKeyFrameIndex = -1
  self.keyframes = @[]
  self.restoreState()

proc compareToOptions*(self: Animation, op: AnimationOptions): bool =
  ## AnimationOptions.compareToAnimation
  op != nil and op.duration == self.duration and op.delay == self.delay and
  op.iterationCount == self.iterationCount and op.easingFunction == self.easingFunction and
  parseAnimationDirection(op.direction) == self.direction and
  parseAnimationFillMode(op.fillMode) == self.fillMode

proc createWithKeyFrames*(keyFrames: AnimationKeyFrames, target: Component, options: AnimationOptions = nil): Animation =
  result = Animation(name: keyFrames.id, target: target, duration: DefaultDuration, delay: DefaultDelay,
    direction: AnimationDirection.Normal, fillMode: AnimationFillMode.Forwards,
    iterationCount: DefaultIterationCount, easingFunction: EasingFunction.Ease,
    currentKeyFrameIndex: -1, keyframes: @[],
    initialFloats: initTable[string, float](), initialColors: initTable[string, int]())
  if not options.isNil:
    result.duration = options.duration
    result.delay = options.delay
    result.iterationCount = options.iterationCount
    result.easingFunction = options.easingFunction
    result.direction = parseAnimationDirection(options.direction)
    result.fillMode = parseAnimationFillMode(options.fillMode)
  for rawKf in keyFrames.keyFrames:
    if rawKf.time.kind == vkDimension and rawKf.time.dimVal.kind == dimPercent:
      let kf = newKeyFrame()
      kf.time = rawKf.time.dimVal.value / 100.0
      kf.easingFunction = result.easingFunction
      kf.directives = rawKf.directives
      result.keyframes.add kf
