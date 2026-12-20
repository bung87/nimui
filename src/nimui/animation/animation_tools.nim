## Functional presets for common animations: shake, flash, and sliding transitions.

import ../core/component
export component
import ../util/color
import ../styles/easing_function
import ./animation_builder

proc shake*(c: Component, direction: string = "horizontal", onComplete: proc() {.closure.} = nil, autoPlay: bool = true): AnimationBuilder =
  result = newAnimationBuilder(c)
  discard result.shake(direction)
  result.onComplete = onComplete
  if autoPlay: result.play()

proc flash*(c: Component, color: Color = Color(0xffdddd), onComplete: proc() {.closure.} = nil, autoPlay: bool = true): AnimationBuilder =
  result = newAnimationBuilder(c)
  discard result.flash(color)
  result.onComplete = onComplete
  if autoPlay: result.play()

proc slideFromLeft*(c: Component, duration: float = 0.2, onComplete: proc() {.closure.} = nil) =
  let destX = c.screenLeft()
  let originX = destX - c.width()
  c.left = originX
  let builder = newAnimationBuilder(c, duration)
  discard builder.setPosition(0.0, "left", originX, absolute = true)
  discard builder.setPosition(100.0, "left", destX, absolute = true)
  builder.onComplete = onComplete
  builder.play()

proc slideToLeft*(c: Component, duration: float = 0.2, onComplete: proc() {.closure.} = nil) =
  let originX = c.screenLeft()
  let destX = originX - c.width()
  let builder = newAnimationBuilder(c, duration)
  discard builder.setPosition(0.0, "left", originX, absolute = true)
  discard builder.setPosition(100.0, "left", destX, absolute = true)
  builder.onComplete = onComplete
  builder.play()
