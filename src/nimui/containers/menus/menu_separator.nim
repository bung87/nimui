## Visual divider line separating groups within popup menus.

import ../../core/component
export component
import ../../core/composite_builder
import ../../layouts/default_layout
import ../../layouts/layout as layoutMod

type
  MenuSeparator* = ref object of Component

  MenuSeparatorBuilder* = ref object of CompositeBuilder

# --- forward declarations (auto) ---
method create*(self: MenuSeparatorBuilder)
proc newMenuSeparatorBuilder*(ms: MenuSeparator): MenuSeparatorBuilder =
  MenuSeparatorBuilder(component: ms)

method create*(self: MenuSeparatorBuilder) =
  let line = newComponent()
  line.addClass("menuseparator-line")
  line.height = 1.0
  discard self.component.addComponent(line)

proc newMenuSeparator*(): MenuSeparator =
  result = MenuSeparator()
  result.layoutFactory = proc(): Layout = newDefaultLayout()
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder = newMenuSeparatorBuilder(MenuSeparator(c))
  result.initComponent("MenuSeparator")
  result.addTypeClasses("MenuSeparator")
