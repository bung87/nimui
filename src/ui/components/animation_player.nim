## Canvas-based frame animator decoding multi-frame bitmap sequences.

import std/options
import ../core/component
export component
import ../components/canvas
import ../geom/size as geomSize
import ../layouts/default_layout
import ../layouts/layout as layoutMod
import ../call_later

type
  AnimationPlayer* = ref object of Canvas
    frameRate*: float
    isPlaying*: bool
    currentFrame*: int
    totalFrames*: int

proc newAnimationPlayer*(): AnimationPlayer =
  result = AnimationPlayer(
    frameRate: 30.0,
    isPlaying: false,
    currentFrame: 0,
    totalFrames: 0
  )
  result.initComponent("AnimationPlayer", "Canvas")
  result.addTypeClasses("AnimationPlayer", "Canvas")
