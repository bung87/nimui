## Read-only text display (Label, Button caption, ...). Rendering/measuring in backend/text_display_impl.
import ../core/component_base
import ../backend/text_base
export text_base

proc newTextDisplay*(): TextDisplay =
  TextDisplay(depth: -1, implFontSize: 14.0, implColor: -1, implBackgroundColor: -1)
