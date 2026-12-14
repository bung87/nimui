## Animated loading spinner component built upon the AtlasPlayer sprite sequencer.

import std/strutils
import ./atlas_player
import ../util/module_properties
import ../util/variant
export atlas_player

type
  Spinner* = ref object of AtlasPlayer

proc newSpinner*(): Spinner =
  result = Spinner(animationDirection: "forward", autoPlay: true, targetFrameRateVal: 60,
                   frames: @[], currentFrameIndex: -1, frameIntervalMs: 1000.0 / 60.0,
                   resourceVal: newVariant(), atlasVal: "", bounceForward: true)
  result.initComponent("Spinner", "AtlasPlayer", "Box")
  result.addTypeClasses("Spinner", "AtlasPlayer", "Box")
  Box(result).registerBoxBehaviours()
  # module.xml defaults (Haxe Macros.applyProperties): haxe.ui.components.spinner.*
  let prefix = "haxe.ui.components.spinner"
  for (name, value) in moduleProperties(prefix):
    case name
    of "targetframerate": result.targetFrameRateVal = parseInt(value)
    of "atlas": result.atlasVal = value
    of "resource": result.resourceVal = toVariant(value)
    else: discard
  result.checkAtlas()
  # improvement over Haxe: default size = size of one atlas frame (Haxe leaves it at 0x0)
  if result.frames.len > 0:
    result.width = result.frames[0].w
    result.height = result.frames[0].h
