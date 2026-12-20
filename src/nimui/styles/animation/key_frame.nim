## Single animation phase executing transition directives against a component.

import std/options
import ../../core/component_base
import ../../events/animation_event
import ../../events/event_type
import ../easing_function
import ../elements/directive
import ../value_tools
import ../value
import ../dimension
import ../../util/color
import std/strutils
import ./util/color_property_details
import ./util/actuator
import ./util/property_details

type
  KeyFrame* = ref object
    directives*: seq[Directive]
    time*: float
    delay*: float
    easingFunction*: EasingFunction
    actuator: Actuator[Component]

proc newKeyFrame*(): KeyFrame =
  KeyFrame(
    directives: @[],
    time: 0.0,
    delay: 0.0,
    easingFunction: EasingFunction.Ease
  )

proc stop*(self: KeyFrame) =
  if not self.actuator.isNil:
    self.actuator.stop()
    self.actuator = nil

proc run*(self: KeyFrame, target: Component, onFinish: proc() {.closure.}) =
  if not self.actuator.isNil or target.isNil:
    return

  let opts = ActuatorOptions(
    delay: self.delay,
    easingFunction: self.easingFunction,
    onComplete: proc() =
      self.actuator = nil
      if not onFinish.isNil: onFinish()
    ,
    onUpdate: proc(time, delta, position: float) =
      discard
  )

  self.actuator = newActuator(target, self.time, opts)

  for d in self.directives:
    let prop = cssToComponentProperty(d.directive)
    case d.value.kind
    of vkColor:
      let st = getTargetColor(target, prop)
      if st.isSome:
        let s = Color(uint32(st.get()))
        let e = Color(uint32(d.value.colVal))
        self.actuator.colorDetails.add newColorPropertyDetails(target, prop, s,
          e.r - s.r, e.g - s.g, e.b - s.b, e.a - s.a)
    of vkDimension:
      if d.value.dimVal.kind == dimPercent:
        let pp = "percent" & capitalizeAscii(prop)
        let startVal = getTargetProperty(target, pp).get(0.0)
        self.actuator.propDetails.add newPropertyDetails(target, pp, startVal, d.value.dimVal.value - startVal)
      else:
        let opt = calcDimension(d.value)
        let st = getTargetProperty(target, prop)
        if opt.isSome and st.isSome:
          self.actuator.propDetails.add newPropertyDetails(target, prop, st.get(), opt.get() - st.get())
    of vkNumber:
      let st = getTargetProperty(target, prop)
      if st.isSome:
        self.actuator.propDetails.add newPropertyDetails(target, prop, st.get(), d.value.numVal - st.get())
    else: discard

  self.actuator.run()
