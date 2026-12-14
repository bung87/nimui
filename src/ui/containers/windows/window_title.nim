## Window title bar: icon, title label and a controls container (port of WindowTitle).

import std/options
import ../../core/component
export component
import ../../core/composite_builder
import ../../containers/hbox
import ../../components/label
import ../../components/image
import ../../layouts/horizontal_layout
import ../../layouts/layout as layoutMod

type
  WindowTitle* = ref object of HBox
    iconDisplay*: Image
    titleLabel*: Label
    controlsContainer*: HBox

  WindowTitleBuilder* = ref object of CompositeBuilder

method addComponent*(self: WindowTitleBuilder, child: Component): Component =
  let t = WindowTitle(self.component)
  if not t.controlsContainer.isNil and child != Component(t.titleLabel) and child != Component(t.controlsContainer):
    t.controlsContainer.show()
    return t.controlsContainer.addComponent(child)
  nil

proc newWindowTitle*(titleText: string = "Window"): WindowTitle =
  result = WindowTitle()
  result.layoutFactory = proc(): Layout = newHorizontalLayout()
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder = WindowTitleBuilder(component: c)
  result.initComponent("WindowTitle", "HBox", "Box")
  result.addTypeClasses("WindowTitle", "HBox", "Box")
  Box(result).registerBoxBehaviours()
  result.percentWidth = some(100.0)
  result.iconDisplay = newImage()
  result.iconDisplay.id = "windowTitleIcon"
  result.iconDisplay.hidden = true
  result.iconDisplay.verticalAlign = "center"
  discard result.addComponent(result.iconDisplay)
  result.titleLabel = newLabel(titleText)
  result.titleLabel.id = "windowTitleLabel"
  result.titleLabel.verticalAlign = "center"
  discard result.addComponent(result.titleLabel)
  result.controlsContainer = newHBox()
  result.controlsContainer.id = "controlsContainer"
  result.controlsContainer.hidden = true
  result.controlsContainer.verticalAlign = "center"
  result.controlsContainer.customStyle.cursor = some("default")
  discard result.addComponent(result.controlsContainer)
