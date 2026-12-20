## Bottom bar of a Window (port of WindowFooter).
import std/options
import ../../containers/hbox
import ../../layouts/horizontal_layout
import ../../layouts/layout as layoutMod

type
  WindowFooter* = ref object of HBox

proc newWindowFooter*(): WindowFooter =
  result = WindowFooter()
  result.layoutFactory = proc(): Layout = newHorizontalLayout()
  result.initComponent("WindowFooter", "HBox", "Box")
  result.addTypeClasses("WindowFooter", "HBox", "Box")
  Box(result).registerBoxBehaviours()
