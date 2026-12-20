## ButtonBar arranging children horizontally and synchronizing component heights.

import ./button_bar
import ../components/button
import ../layouts/horizontal_layout
import ../layouts/layout as layoutMod
export button_bar
export horizontal_layout

type
  HorizontalButtonBar* = ref object of ButtonBar

  HorizontalButtonBarLayout* = ref object of HorizontalLayout

# --- forward declarations (auto) ---
method resizeChildren*(self: HorizontalButtonBarLayout)
proc newHorizontalButtonBarLayout*(): HorizontalButtonBarLayout =
  result = HorizontalButtonBarLayout()
  result.calcFullWidths = true
  result.roundFullWidths = true

method resizeChildren*(self: HorizontalButtonBarLayout) =
  procCall self.HorizontalLayout.resizeChildren()
  var maxH = 0.0
  for child in self.component.childComponents:
    if child.includeInLayout and child.height() > maxH:
      maxH = child.height()

  for child in self.component.childComponents:
    if child of Button and child.includeInLayout:
      child.height = maxH

proc newHorizontalButtonBar*(): HorizontalButtonBar =
  result = HorizontalButtonBar(toggleVal: true, allowUnselectionVal: false, selectedIndexVal: -1)
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder = newButtonBarBuilder(ButtonBar(c))
  result.layoutFactory = proc(): Layout = newHorizontalButtonBarLayout()
  result.initComponent("HorizontalButtonBar", "ButtonBar", "Box")
  result.addTypeClasses("HorizontalButtonBar", "ButtonBar", "Box")
  Box(result).registerBoxBehaviours()
  ButtonBar(result).registerButtonBarBehaviours()
