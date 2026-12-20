## Frame-based property tweening engine driving animations.

import std/[strutils, times, options, math]
import ../../../core/component_base
import ../../../core/style_props
import ../../style
import ../../../util/color
import ../../../util/variant
import ../../../util/timer
import ../../../call_later
import ../../easing_function
import ../../value
import ../../value_tools
import ./property_details
import ./color_property_details
import ./string_property_details

type
  EaseProc* = proc(k: float): float {.closure.}

proc easeLinear*(k: float): float = k
proc easeIn*(k: float): float = k * k * k
proc easeOut*(k: float): float =
  let t = k - 1.0
  t * t * t + 1.0
proc easeInOut*(k: float): float =
  var t = k / 0.5
  if t < 1.0: 0.5 * t * t * t
  else:
    t -= 2.0
    0.5 * (t * t * t + 2.0)

proc getEaseProc*(fn: EasingFunction): EaseProc =
  case fn
  of EasingFunction.Linear: easeLinear
  of EasingFunction.EaseIn: easeIn
  of EasingFunction.EaseOut: easeOut
  of EasingFunction.Ease, EasingFunction.EaseInOut: easeInOut

type
  ActuatorOptions* = ref object
    delay*: float
    easingFunction*: EasingFunction
    onComplete*: proc() {.closure.}
    onUpdate*: proc(time, delta, position: float) {.closure.}

  Actuator*[T] = ref object
    target*: T
    duration*: float
    delay*: float
    currentTime*: float
    stopped*: bool
    easeFunc*: EaseProc
    onComplete*: proc() {.closure.}
    onUpdate*: proc(time, delta, position: float) {.closure.}
    propDetails*: seq[PropertyDetails[T]]
    colorDetails*: seq[ColorPropertyDetails[T]]
    stringDetails*: seq[StringPropertyDetails[T]]

proc cssToComponentProperty*(css: string): string =
  ## StyleUtil.styleProperty2ComponentProperty: background-color -> backgroundColor
  var up = false
  for ch in css:
    if ch == '-': up = true
    elif up: result.add toUpperAscii(ch); up = false
    else: result.add ch

proc setTargetProperty*(target: Component, prop: string, val: float) =
  if not target.animSet.isNil and target.animSet(prop, val): return
  case prop
  of "left": target.left = val
  of "top": target.top = val
  of "width": target.width = val
  of "height": target.height = val
  of "opacity": target.opacity = val
  of "percentWidth": target.percentWidth = some(val)
  of "percentHeight": target.percentHeight = some(val)
  else: discard

proc getTargetProperty*(target: Component, prop: string): Option[float] =
  if not target.animGet.isNil:
    let r = target.animGet(prop)
    if r.isSome: return r
  case prop
  of "left": some(target.left)
  of "top": some(target.top)
  of "width": some(target.width)
  of "height": some(target.height)
  of "opacity": some(target.opacity)
  of "percentWidth": (if target.percentWidth.isSome: target.percentWidth else: some(0.0))
  of "percentHeight": (if target.percentHeight.isSome: target.percentHeight else: some(0.0))
  else: none(float)

proc getTargetColor*(target: Component, prop: string): Option[int] =
  ## Haxe @:style property getter: customStyle value, falling back to the computed style
  template pick(f: untyped): Option[int] =
    if not target.customStyleRaw.isNil and target.customStyle.f.isSome: target.customStyle.f
    elif not target.style.isNil: target.style.f
    else: none(int)
  case prop
  of "backgroundColor": pick(backgroundColor)
  of "backgroundColorEnd": pick(backgroundColorEnd)
  of "color": pick(color)
  of "borderColor": pick(borderLeftColor)
  else: none(int)

proc setTargetColor*(target: Component, prop: string, val: int) =
  if target.customStyleRaw.isNil: target.customStyle = newStyle()
  case prop
  of "backgroundColor": target.customStyle.backgroundColor = some(val)
  of "backgroundColorEnd": target.customStyle.backgroundColorEnd = some(val)
  of "color": target.customStyle.color = some(val)
  of "borderColor":
    for f in [0, 1, 2, 3]:
      case f
      of 0: target.customStyle.borderLeftColor = some(val)
      of 1: target.customStyle.borderRightColor = some(val)
      of 2: target.customStyle.borderTopColor = some(val)
      else: target.customStyle.borderBottomColor = some(val)
  else: return
  target.invalidateComponentStyle()

var gFrameCallbacks: seq[proc(stamp: float) {.closure.}] = @[]
var gDispatchingCallbacks = false

proc processFrameCallbacks() =
  if not gDispatchingCallbacks or gFrameCallbacks.len == 0:
    gDispatchingCallbacks = false
    return
  callLater(proc() =
    let stamp = epochTime()
    let list = gFrameCallbacks
    for cb in list:
      cb(stamp)
    processFrameCallbacks()
  )

proc registerFrameCallback(fn: proc(stamp: float) {.closure.}) =
  gFrameCallbacks.add(fn)
  if not gDispatchingCallbacks:
    gDispatchingCallbacks = true
    processFrameCallbacks()

proc unregisterFrameCallback(fn: proc(stamp: float) {.closure.}) =
  callLater(proc() =
    let idx = gFrameCallbacks.find(fn)
    if idx != -1:
      gFrameCallbacks.delete(idx)
    if gFrameCallbacks.len == 0:
      gDispatchingCallbacks = false
  )

proc stop*[T](self: Actuator[T]) =
  self.stopped = true
  self.target = nil

proc finish*[T](self: Actuator[T]) =
  self.stopped = true
  if not self.onComplete.isNil:
    self.onComplete()

proc apply*[T](self: Actuator[T], position: float) =
  if self.stopped or self.target.isNil:
    return
  let pos = self.easeFunc(position)

  when T is Component:
    for d in self.propDetails:
      let newPos = d.start + (d.change * pos)
      setTargetProperty(self.target, d.propertyName, newPos)
      d.lastValue = some(newPos)
    for d in self.colorDetails:
      let c = fromComponents(
        clamp(int(round(float(d.start.r) + float(d.changeR) * pos)), 0, 255),
        clamp(int(round(float(d.start.g) + float(d.changeG) * pos)), 0, 255),
        clamp(int(round(float(d.start.b) + float(d.changeB) * pos)), 0, 255),
        clamp(int(round(float(d.start.a) + float(d.changeA) * pos)), 0, 255))
      setTargetColor(self.target, d.propertyName, int(uint32(c)))

proc nextFrame*[T](self: Actuator[T], stamp: float) =
  if self.stopped or self.target.isNil:
    return
  when T is Component:
    if self.target.isDisposed:        # the animated component went away (view switched): stop quietly
      self.stopped = true
      self.target = nil
      return
  let currentTime = stamp
  var delta = currentTime - self.currentTime
  if self.delay < 0:
    delta += -self.delay

  var pos = if self.duration > 0: delta / self.duration else: 1.0
  if pos > 1.0: pos = 1.0

  self.apply(pos)

  if not self.onUpdate.isNil:
    self.onUpdate(currentTime, delta, pos)

  if delta >= self.duration:
    self.finish()

proc run*[T](self: Actuator[T]) =
  self.stopped = false
  if self.duration <= 0.0:
    self.apply(1.0)
    self.finish()
    return

  self.currentTime = epochTime()
  let cb = proc(stamp: float) {.closure.} =
    self.nextFrame(stamp)

  if self.delay > 0:
    discard delay(proc() = registerFrameCallback(cb), int(self.delay * 1000.0))
  else:
    registerFrameCallback(cb)

proc newActuator*[T](target: T, duration: float, options: ActuatorOptions = nil): Actuator[T] =
  result = Actuator[T](
    target: target,
    duration: duration,
    delay: 0.0,
    stopped: false,
    easeFunc: easeLinear,
    propDetails: @[],
    colorDetails: @[],
    stringDetails: @[]
  )
  if not options.isNil:
    result.delay = options.delay
    result.easeFunc = getEaseProc(options.easingFunction)
    result.onComplete = options.onComplete
    result.onUpdate = options.onUpdate
