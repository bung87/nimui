## Card-style panel container with dedicated header, scrollable body content, and footer regions.

import std/options
import ../core/component
export component
import ../core/composite_builder
import ../containers/box
import ../containers/vbox
import ../containers/hbox
import ../containers/header
import ../containers/footer
import ../components/label
import ../components/image
import ../layouts/vertical_layout
import ../layouts/horizontal_layout
import ../layouts/layout as layoutMod
import ../styles/style
import ../util/variant
import ../behaviours/behaviour
import ../behaviours/data_behaviour

type
  PanelHeader* = ref object of HBox
    titleIcon*: Image
    titleLabel*: Label

# --- forward declarations (auto) ---
proc text*(self: PanelHeader): string {.inline.}
proc `text=`*(self: PanelHeader, val: string)
proc icon*(self: PanelHeader): Variant {.inline.}
proc `icon=`*(self: PanelHeader, val: Variant)
proc newPanelHeader*(): PanelHeader =
  result = PanelHeader()
  result.layoutFactory = proc(): Layout = newHorizontalLayout()
  result.initComponent("PanelHeader", "HBox", "Box")
  result.addTypeClasses("PanelHeader", "HBox", "Box")
  Box(result).registerBoxBehaviours()
  result.percentWidth = 100.0

  result.titleIcon = newImage()
  result.titleIcon.id = "titleIcon"
  result.titleIcon.hidden = true
  discard result.addComponent(result.titleIcon)

  result.titleLabel = newLabel()
  result.titleLabel.id = "titleLabel"
  result.titleLabel.percentWidth = 100.0
  result.titleLabel.hidden = true
  discard result.addComponent(result.titleLabel)

proc text*(self: PanelHeader): string {.inline.} =
  self.titleLabel.text

proc `text=`*(self: PanelHeader, val: string) =
  self.titleLabel.text = val
  self.titleLabel.hidden = (val.len == 0)

proc icon*(self: PanelHeader): Variant {.inline.} =
  self.titleIcon.resource

proc `icon=`*(self: PanelHeader, val: Variant) =
  self.titleIcon.resource = val
  self.titleIcon.hidden = val.isNull

type
  PanelFooter* = ref object of HBox

proc newPanelFooter*(): PanelFooter =
  result = PanelFooter()
  result.layoutFactory = proc(): Layout = newHorizontalLayout()
  result.initComponent("PanelFooter", "HBox", "Box")
  result.addTypeClasses("PanelFooter", "HBox", "Box")
  Box(result).registerBoxBehaviours()
  result.percentWidth = 100.0

type
  Panel* = ref object of VBox
    headerContainer*: Box
    contentContainer*: Box
    footerContainer*: Box

  PanelBuilder* = ref object of CompositeBuilder
    header*: PanelHeader
    footer*: PanelFooter

proc newPanelBuilder*(p: Panel): PanelBuilder =
  PanelBuilder(component: p, header: nil, footer: nil)

method create*(self: PanelBuilder) =
  let p = Panel(self.component)
  p.headerContainer = newBox()
  p.headerContainer.id = "headerContainer"
  p.headerContainer.percentWidth = 100.0
  p.headerContainer.hidden = true
  discard p.addComponent(p.headerContainer)

  p.contentContainer = newBox()
  p.contentContainer.id = "contentContainer"
  p.contentContainer.addClass("panel-content")
  p.contentContainer.percentWidth = 100.0
  p.contentContainer.percentHeight = 100.0
  discard p.addComponent(p.contentContainer)

  p.footerContainer = newBox()
  p.footerContainer.id = "footerContainer"
  p.footerContainer.percentWidth = 100.0
  p.footerContainer.hidden = true
  discard p.addComponent(p.footerContainer)

method addComponent*(self: PanelBuilder, child: Component): Component =
  let p = Panel(self.component)
  if child == p.headerContainer or child == p.contentContainer or child == p.footerContainer:
    return nil

  if child of Header:
    if self.header.isNil:
      self.header = newPanelHeader()
      discard p.headerContainer.addComponent(self.header)
      p.headerContainer.show()
    for c in child.childComponents:
      discard self.header.addComponent(c)
    return child
  elif child of Footer:
    if self.footer.isNil:
      self.footer = newPanelFooter()
      discard p.footerContainer.addComponent(self.footer)
      p.footerContainer.show()
    for c in child.childComponents:
      discard self.footer.addComponent(c)
    return child

  p.contentContainer.addComponent(child)

proc ensureHeader*(p: Panel): PanelHeader =
  let builder = PanelBuilder(p.compositeBuilder)
  if builder.header.isNil:
    builder.header = newPanelHeader()
    discard p.headerContainer.addComponent(builder.header)
    p.headerContainer.show()
  builder.header

type
  PanelTextBehaviour* = ref object of DataBehaviour
  PanelIconBehaviour* = ref object of DataBehaviour

method validateData*(self: PanelTextBehaviour) =
  Panel(self.component).ensureHeader().text = self.value.toString()
method validateData*(self: PanelIconBehaviour) =
  Panel(self.component).ensureHeader().icon = self.value

proc newPanel*(titleText: string = ""): Panel =
  result = Panel()
  result.layoutFactory = proc(): Layout = newVerticalLayout()
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder = newPanelBuilder(Panel(c))
  result.initComponent("Panel", "VBox", "Box")
  result.addTypeClasses("Panel", "VBox", "Box")
  Box(result).registerBoxBehaviours()
  result.behaviours.register("text", proc(c: ComponentRoot): Behaviour =
    let b = PanelTextBehaviour(); b.initBehaviour(c); b)
  result.behaviours.register("icon", proc(c: ComponentRoot): Behaviour =
    let b = PanelIconBehaviour(); b.initBehaviour(c); b)
  if titleText.len > 0: result.behaviours.set("text", toVariant(titleText))
