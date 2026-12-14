## ButtonBar arranging children vertically and synchronizing component widths.

import ./button_bar
import ../components/button
import ../layouts/vertical_layout
import ../layouts/layout as layoutMod
export button_bar
export vertical_layout

type
  VerticalButtonBar* = ref object of ButtonBar

  VerticalButtonBarLayout* = ref object of VerticalLayout

# --- forward declarations (auto) ---
method resizeChildren*(self: VerticalButtonBarLayout)
proc newVerticalButtonBarLayout*(): VerticalButtonBarLayout =
  result = VerticalButtonBarLayout()
  result.calcFullHeights = true

method resizeChildren*(self: VerticalButtonBarLayout) =
  procCall self.VerticalLayout.resizeChildren()
  var maxW = 0.0
  for child in self.component.childComponents:
    if child.includeInLayout and child.width() > maxW:
      maxW = child.width()

  for child in self.component.childComponents:
    if child of Button and child.includeInLayout:
      child.width = maxW

proc newVerticalButtonBar*(): VerticalButtonBar =
  result = VerticalButtonBar(toggleVal: true, allowUnselectionVal: false, selectedIndexVal: -1)
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder = newButtonBarBuilder(ButtonBar(c))
  result.layoutFactory = proc(): Layout = newVerticalButtonBarLayout()
  result.initComponent("VerticalButtonBar", "ButtonBar", "Box")
  result.addTypeClasses("VerticalButtonBar", "ButtonBar", "Box")
  Box(result).registerBoxBehaviours()
  ButtonBar(result).registerButtonBarBehaviours()
