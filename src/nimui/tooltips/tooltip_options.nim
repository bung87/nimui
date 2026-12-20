## Tooltip display options and spatial trigger bounds.

import ../util/variant
import ../containers/box
import ../events/item_renderer_event

type
  ToolTipOptions* = object
    tipData*: Variant
    renderer*: ItemRenderer

  ToolTipRegionOptions* = ref object
    ## Haxe ToolTipRegionOptions = ToolTipOptions & {left, top, width, height} (a ref so it can be
    ## registered, unregistered and compared by identity)
    tipData*: Variant
    renderer*: ItemRenderer
    left*: float
    top*: float
    width*: float
    height*: float
