## Button that defaults to toggle mode (port of haxe.ui.components.Toggle).

import ../util/variant
import ../layouts/layout as layoutMod
import ./button
export button

type
  Toggle* = ref object of Button

proc newToggle*(text: string = "", icon: Variant = newVariant()): Toggle =
  result = Toggle()
  result.setupButton(proc(): Layout = newButtonLayout(), "Toggle", "Button", "InteractiveComponent")
  result.toggle = true
  if text.len > 0: result.text = text
  if not icon.isNull: result.behaviours.set("icon", icon)
