## Groupbox container with a title notch in its top border, optional icon and collapse toggle
## (port of haxe.ui.containers.Frame).

import std/options
import ../core/component
export component
import ../core/composite_builder
import ../containers/box
import ../containers/header
import ../components/label
import ../components/image
import ../geom/size as geomSize
import ../layouts/default_layout
import ../layouts/layout as layoutMod
import ../behaviours/behaviour
import ../behaviours/data_behaviour
import ../styles/style
import ../events/mouse_event
import ../util/variant
export default_layout
export data_behaviour

type
  Frame* = ref object of Box
    collapsibleVal*: bool
    collapsedVal*: bool
  FrameLayout* = ref object of DefaultLayout
  FrameBuilder* = ref object of CompositeBuilder
    border*: Box
    contents*: Box
    title*: Label
    header*: Header
    cachedPercentHeight*: Option[float]
    cachedHeight*: Option[float]

proc newFrame*(text: string = ""): Frame
proc collapsed*(self: Frame): bool {.inline.}
proc `collapsed=`*(self: Frame, v: bool) {.inline.}

proc newFrameLayout*(): FrameLayout = FrameLayout()

method resizeChildren*(self: FrameLayout) =
  let c = self.component
  let border = findComponent[Box](c, "frame-border", recursive = false)
  let contents = findComponent[Box](c, "frame-contents", recursive = false)
  let label = findComponent[Label](c, "frame-title", recursive = false)
  let icon = findComponent[Image](c, "frame-icon", recursive = false)
  let line1 = findComponent[Component](c, "frame-left-line", recursive = false)
  let line2 = findComponent[Component](c, "frame-right-line", recursive = false)
  if border.isNil or contents.isNil or label.isNil or line1.isNil or line2.isNil: return

  border.width = c.width() - self.paddingLeft() - self.paddingRight()
  border.height = c.height() - self.paddingTop() - self.paddingBottom() - (label.height() / 2)
  if not c.autoWidth(): contents.width = border.width()
  if not c.autoHeight(): contents.height = border.height() - (label.height() / 2)

  var labelOffsetLeft = 0.0
  var headerWidth = label.width()
  let frameHeader = findComponent[Header](c, "frame-header", recursive = false)
  if not frameHeader.isNil: headerWidth += frameHeader.width()
  if not icon.isNil:
    labelOffsetLeft += self.horizontalSpacing()
    headerWidth += labelOffsetLeft + icon.width() + self.horizontalSpacing()
  line2.width = c.width() - self.paddingLeft() - self.paddingRight() - headerWidth - line1.width()

method repositionChildren*(self: FrameLayout) =
  let c = self.component
  let border = findComponent[Box](c, "frame-border", recursive = false)
  let contents = findComponent[Box](c, "frame-contents", recursive = false)
  let label = findComponent[Label](c, "frame-title", recursive = false)
  let icon = findComponent[Image](c, "frame-icon", recursive = false)
  let line1 = findComponent[Component](c, "frame-left-line", recursive = false)
  let line2 = findComponent[Component](c, "frame-right-line", recursive = false)
  if border.isNil or contents.isNil or label.isNil or line1.isNil or line2.isNil: return

  border.left = self.paddingLeft()
  border.top = c.height() - border.height() - self.paddingBottom()
  var labelOffsetLeft = 0.0
  let frameHeader = findComponent[Header](c, "frame-header", recursive = false)
  if not frameHeader.isNil:
    frameHeader.left = labelOffsetLeft + border.left + line1.width()
    frameHeader.top = line1.top - (frameHeader.height() / 2)
    labelOffsetLeft += frameHeader.width() - self.horizontalSpacing()

  contents.left = border.left
  contents.top = border.top + (label.height() / 2)
  line1.left = border.left
  line1.top = border.top
  line2.left = border.width() - line2.width() + border.left
  line2.top = border.top
  if not icon.isNil:
    labelOffsetLeft += self.horizontalSpacing()
    icon.left = labelOffsetLeft + border.left + line1.width()
    icon.top = line1.top - (icon.height() / 2)
    labelOffsetLeft += icon.width() + self.horizontalSpacing()
  label.left = labelOffsetLeft + border.left + line1.width()
  label.top = self.paddingTop()

method calcAutoSize*(self: FrameLayout, exclusions: seq[Component] = @[]): Size =
  result = procCall self.DefaultLayout.calcAutoSize(exclusions)
  let c = self.component
  let label = findComponent[Label](c, "frame-title", recursive = false)
  if label.isNil: return
  result.height += label.height()
  if label.width() > result.width:
    let contents = findComponent[Box](c, "frame-contents", recursive = false)
    if label.width() > contents.width():
      result.width = label.width() + self.paddingLeft() + self.paddingRight()
      let frameHeader = findComponent[Header](c, "frame-header", recursive = false)
      if not frameHeader.isNil: result.width += frameHeader.width()
      let icon = findComponent[Image](c, "frame-icon", recursive = false)
      if not icon.isNil: result.width += icon.width() + self.horizontalSpacing()
      let line1 = findComponent[Component](c, "frame-left-line", recursive = false)
      if not line1.isNil: result.width += line1.width()
      result.width += self.childPaddingLeft(contents) + self.childPaddingRight(contents)
    else:
      result.width = contents.width() + self.paddingLeft() + self.paddingRight()

proc newFrameBuilder*(fr: Frame): FrameBuilder =
  FrameBuilder(component: fr, cachedPercentHeight: none(float), cachedHeight: none(float))

method create*(self: FrameBuilder) =
  let fr = Frame(self.component)
  self.border = newBox()
  self.border.id = "frame-border"
  self.border.addClass("frame-border")
  self.border.includeInLayout = false
  discard fr.addComponent(self.border)

  self.contents = newBox()
  self.contents.id = "frame-contents"
  self.contents.addClass("frame-contents")
  discard fr.addComponent(self.contents)

  self.title = newLabel("")
  self.title.id = "frame-title"
  self.title.addClass("frame-title")
  self.title.includeInLayout = false
  discard fr.addComponent(self.title)

  for name in ["frame-left-line", "frame-right-line"]:
    let line = newComponent()
    line.id = name
    line.addClass(name)
    line.includeInLayout = false
    discard fr.addComponent(line)

proc onExpandCollapseClicked(self: FrameBuilder) =
  let fr = Frame(self.component)
  fr.collapsed = not fr.collapsed

proc addCollapsibleHeader*(self: FrameBuilder) =
  let fr = self.component
  fr.addClass("collapsible-frame")
  var header = findComponent[Header](fr, "frame-header", recursive = false)
  if header.isNil:
    header = newHeader()
    header.id = "frame-header"
    header.addClass("frame-header")
    header.includeInLayout = false
    discard fr.addComponent(header)
  let selfRef = self
  var icon = findComponent[Image](header, "frame-collapse-expand-icon")
  if icon.isNil:
    icon = newImage()
    icon.id = "frame-collapse-expand-icon"
    icon.addClass("frame-collapse-expand-icon")
    icon.addClass("expanded")
    discard header.addComponent(icon)
    icon.onClick = proc(e: MouseEvent) = selfRef.onExpandCollapseClicked()
  let title = findComponent[Label](fr, "frame-title", recursive = false)
  if not title.isNil: title.onClick = proc(e: MouseEvent) = selfRef.onExpandCollapseClicked()
  let frameIcon = findComponent[Image](fr, "frame-icon", recursive = false)
  if not frameIcon.isNil: frameIcon.onClick = proc(e: MouseEvent) = selfRef.onExpandCollapseClicked()

proc removeCollapsibleHeader*(self: FrameBuilder) =
  self.component.removeClass("collapsible-frame")
  let header = findComponent[Header](self.component, "frame-header", recursive = false)
  if not header.isNil: discard self.component.removeComponent(header)

method addComponent*(self: FrameBuilder, child: Component): Component =
  if child of Header:
    self.header = Header(child)
    child.id = "frame-header"
    child.addClass("frame-header")
    child.includeInLayout = false
  elif child.id notin ["frame-border", "frame-contents", "frame-title", "frame-icon",
                       "frame-left-line", "frame-right-line"]:
    if not self.contents.isNil:
      return self.contents.addComponent(child)
  nil

method applyStyle*(self: FrameBuilder, style: Style) =
  if not style.isNil and not style.icon.isNull:
    Frame(self.component).behaviours.set("icon", style.icon)

# ---- behaviours -----------------------------------------------------------------------
type
  FrameTextBehaviour* = ref object of DataBehaviour
  FrameIconBehaviour* = ref object of DataBehaviour
  FrameCollapsibleBehaviour* = ref object of DataBehaviour
  FrameCollapsedBehaviour* = ref object of DataBehaviour

method validateData*(self: FrameTextBehaviour) =
  let label = findComponent[Label](self.component, "frame-title", recursive = false)
  if not label.isNil: label.text = self.value.toString()

method validateData*(self: FrameIconBehaviour) =
  var icon = findComponent[Image](self.component, "frame-icon", recursive = false)
  if icon.isNil:
    icon = newImage()
    icon.addClass("frame-icon")
    icon.id = "frame-icon"
    icon.includeInLayout = false
    discard self.component.addComponent(icon)
  icon.behaviours.set("resource", self.value)

method validateData*(self: FrameCollapsibleBehaviour) =
  let builder = FrameBuilder(self.component.compositeBuilder)
  if self.value.toBool(): builder.addCollapsibleHeader() else: builder.removeCollapsibleHeader()

method validateData*(self: FrameCollapsedBehaviour) =
  let fr = Frame(self.component)
  let builder = FrameBuilder(fr.compositeBuilder)
  builder.addCollapsibleHeader()
  fr.collapsibleVal = true
  let header = findComponent[Header](fr, "frame-header", recursive = false)
  let border = findComponent[Box](fr, "frame-border", recursive = false)
  let contents = findComponent[Box](fr, "frame-contents", recursive = false)
  let icon = findComponent[Image](header, "frame-collapse-expand-icon")
  fr.collapsedVal = self.value.toBool()
  if self.value.toBool():
    if not icon.isNil: icon.swapClass("collapsed", "expanded")
    border.swapClass("collapsed", "expanded")
    contents.swapClass("collapsed", "expanded")
    if fr.percentHeight().isSome: builder.cachedPercentHeight = fr.percentHeight()
    elif fr.userHeight.isSome: builder.cachedHeight = fr.userHeight
    fr.percentHeightVal = none(float)
    fr.userHeight = none(float)
    fr.invalidateComponentLayout()
  else:
    if not icon.isNil: icon.swapClass("expanded", "collapsed")
    border.swapClass("expanded", "collapsed")
    contents.swapClass("expanded", "collapsed")
    if builder.cachedPercentHeight.isSome: fr.percentHeight = builder.cachedPercentHeight
    elif builder.cachedHeight.isSome: fr.height = builder.cachedHeight.get()

proc registerFrameBehaviours*(self: Frame) =
  self.behaviours.register("text", proc(c: ComponentRoot): Behaviour =
    let b = FrameTextBehaviour(); b.initBehaviour(c); b)
  self.behaviours.register("icon", proc(c: ComponentRoot): Behaviour =
    let b = FrameIconBehaviour(); b.initBehaviour(c); b)
  self.behaviours.register("collapsible", proc(c: ComponentRoot): Behaviour =
    let b = FrameCollapsibleBehaviour(); b.initBehaviour(c); b, toVariant(false))
  self.behaviours.register("collapsed", proc(c: ComponentRoot): Behaviour =
    let b = FrameCollapsedBehaviour(); b.initBehaviour(c); b, toVariant(false))

proc newFrame*(text: string = ""): Frame =
  result = Frame(collapsibleVal: false, collapsedVal: false)
  result.layoutFactory = proc(): Layout = newFrameLayout()
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder = newFrameBuilder(Frame(c))
  result.initComponent("Frame", "Box")
  result.addTypeClasses("Frame", "Box")
  Box(result).registerBoxBehaviours()
  result.registerFrameBehaviours()
  if text.len > 0: result.behaviours.set("text", toVariant(text))

proc collapsed*(self: Frame): bool {.inline.} = self.collapsedVal
proc `collapsed=`*(self: Frame, v: bool) {.inline.} = self.behaviours.set("collapsed", toVariant(v))
proc collapsible*(self: Frame): bool {.inline.} = self.collapsibleVal
proc `collapsible=`*(self: Frame, v: bool) =
  self.collapsibleVal = v
  self.behaviours.set("collapsible", toVariant(v))
