## Global UI framework context holding the active screen, composite stylesheet, and configuration.

import ../backend/screen_base
import ../backend/toolkit_options
import ../styles/composite_style_sheet

type
  ToolkitContext* = ref object
    screen*: ScreenBase
    styleSheet*: CompositeStyleSheet
    initialized*: bool
    pixelsPerRem*: float
    scale*: float
    scaleX*: float
    scaleY*: float

var gToolkit*: ToolkitContext = nil

proc toolkit*(): ToolkitContext =
  if gToolkit.isNil:
    gToolkit = ToolkitContext(
      screen: newScreenBase(),
      styleSheet: newCompositeStyleSheet(),
      initialized: true,
      pixelsPerRem: 16.0,
      scale: 1.0,
      scaleX: 1.0,
      scaleY: 1.0
    )
  gToolkit
