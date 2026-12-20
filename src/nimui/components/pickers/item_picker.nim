## ItemPicker: a trigger (renderer + icon) that opens a data panel in a floating container
## (faithful port of haxe.ui.components.pickers.ItemPicker / ItemPickerBuilder / ItemPickerHandler).

import std/[options, strutils]
import ../../core/component
export component
import ../../core/interactive_component
import ../../core/composite_builder
import ../../core/screen
import ../../core/basic_item_renderer
import ../../core/item_renderer as itemRendererMod
import ../../core/toolkit_bridge
import ../../toolkit as toolkitMod
import ../../containers/box
import ../../containers/hbox
import ../../components/image
import ../../layouts/default_layout
import ../../layouts/layout as layoutMod
import ../../geom/size as geomSize
import ../../data/data_source
import ../../data/array_data_source
import ../../util/variant
import ../../events/ui_event
import ../../events/mouse_event
import ../../events/menu_event
export interactive_component

type
  ItemPickerHandler* = ref object of RootObj
    builder*: ItemPickerBuilder
    picker*: ItemPicker
    renderer*: Component
    panel*: Component

  ItemPicker* = ref object of InteractiveComponent
    selectionType*: string
    panelPosition*: string
    panelOrigin*: string
    panelWidth*: Option[float]
    isPanelOpen*: bool
    dataSourceVal*: DataSource[Variant]
    panelSelectionEventName*: string
    handlerFactory*: proc(): ItemPickerHandler {.closure.}
    builderFactory*: proc(ip: ItemPicker): ItemPickerBuilder {.closure.}

  ItemPickerBuilder* = ref object of CompositeBuilder
    picker*: ItemPicker
    renderer*: Component
    panel*: Component
    panelContainer*: Box
    handler*: ItemPickerHandler
    panelFiller: Component
    panelEventsPaused: bool
    triggerTargets: seq[Component]
    triggerListeners: seq[(Component, proc(e: MouseEvent))]

  ItemPickerLayout* = ref object of DefaultLayout

# ---------------------------------------------------------------- handler (overridable)
method applyDataSource*(self: ItemPickerHandler, ds: DataSource[Variant]) {.base.} = discard
method onPanelShown*(self: ItemPickerHandler) {.base.} = discard
method onPanelHidden*(self: ItemPickerHandler) {.base.} = discard
method onPanelSelection*(self: ItemPickerHandler, event: UIEvent) {.base.} = discard

proc pausePanelEvents*(self: ItemPickerHandler) =
  if not self.builder.isNil: self.builder.panelEventsPaused = true
proc resumePanelEvents*(self: ItemPickerHandler) =
  if not self.builder.isNil: self.builder.panelEventsPaused = false

# ---------------------------------------------------------------- layout
method resizeChildren*(self: ItemPickerLayout) =
  procCall self.DefaultLayout.resizeChildren()
  let usable = self.usableSize()
  let renderer = self.component.findComponent[:Component]("itemPickerRenderer")
  if renderer.isNil: return
  # (Haxe only does this when the width is explicit; with our content-based auto size the
  #  picker is always at least 100px wide, so the renderer can always fill it)
  renderer.width = usable.width
  let itemText = self.component.findComponent[:Component]("itemText")
  if not itemText.isNil: itemText.percentWidth = 100.0
  if not self.component.autoHeight():
    renderer.height = usable.height

method calcAutoSize*(self: ItemPickerLayout, exclusions: seq[Component] = @[]): Size =
  ## Haxe returns a fixed 100x50. nimui improvement: at least 100 wide, as tall as the renderer
  ## (+ padding) so a default picker is not 50px tall; falls back to 50 when there is no content.
  let content = procCall self.DefaultLayout.calcAutoSize(exclusions)
  newSize(max(100.0, content.width), (if content.height > 0: content.height else: 50.0))

# ---------------------------------------------------------------- default renderer
proc newDefaultItemPickerRenderer(): HBox =
  result = newHBox()
  discard result.addComponent(Component(newBasicItemRenderer()))
  let icon = newImage()
  icon.id = "itemPickerTriggerIcon"
  icon.addClass("item-picker-trigger-icon")
  discard result.addComponent(icon)

# ---------------------------------------------------------------- builder
proc cssNameOf(self: ItemPickerBuilder): string =
  ## Haxe Component.cssName: composite builder's cssName, else the lower-cased class name
  let n = self.cssName()
  if n.len > 0: n else: self.picker.nodeName

proc triggerTarget(self: ItemPickerBuilder): Component =
  if not self.renderer.isNil:
    let target = self.renderer.findComponent[:Component]("itemPickerTrigger")
    if not target.isNil: return target
  Component(self.picker)

proc hidePanel*(self: ItemPickerBuilder)
proc showPanel*(self: ItemPickerBuilder)

proc onPanelSelection(self: ItemPickerBuilder, event: UIEvent) =
  if self.panelEventsPaused: return
  self.handler.onPanelSelection(event)
  if not event.canceled:
    let changeEvent = newUIEvent(EventChange)
    changeEvent.relatedComponent = event.relatedComponent
    changeEvent.relatedEvent = event
    self.picker.dispatch(changeEvent)
  self.hidePanel()

proc makePanelListener(self: ItemPickerBuilder): proc(e: UIEvent) =
  result = proc(e: UIEvent) = self.onPanelSelection(e)

var itemPickerSelectionListeners: seq[(Component, proc(e: UIEvent))]  # keeps listener identity for unregister

proc registerPanelEvents(self: ItemPickerBuilder) =
  if self.panel.isNil: return
  let l = self.makePanelListener()
  itemPickerSelectionListeners.add (self.panel, l)
  if self.picker.panelSelectionEventName == "change": self.panel.registerEvent(EventChange, l)
  elif self.picker.panelSelectionEventName == "menuselected":
    self.panel.registerEvent(EventMenuSelected, proc(e: MenuEvent) = l(e))
  else: self.panel.registerEvent(EventClick, proc(e: MouseEvent) = l(e))

proc onTrigger(self: ItemPickerBuilder) =
  if not self.picker.isPanelOpen:
    self.picker.focus = true
    self.showPanel()
  else:
    self.hidePanel()

proc registerTriggerEvents(self: ItemPickerBuilder) =
  let target = self.triggerTarget()
  target.addClass("item-picker-trigger")
  if target in self.triggerTargets: return     # Haxe de-duplicates identical listeners
  self.triggerTargets.add target
  let selfRef = self
  let listener = proc(e: MouseEvent) = selfRef.onTrigger()
  self.triggerListeners.add (target, listener)
  target.registerEvent(EventMouseDown, listener)

proc onScreenMouseDown(self: ItemPickerBuilder, event: MouseEvent) =
  if self.triggerTarget().hitTest(event.screenX, event.screenY): return
  if self.panelContainer.hitTest(event.screenX, event.screenY): return
  self.hidePanel()

proc positionPanel(self: ItemPickerBuilder) =
  if self.panel.isNil: return
  let picker = self.picker
  let scr = screen.instance()
  var panelPosition = picker.panelPosition
  var panelOrigin = picker.panelOrigin
  var panelWidth = picker.width()
  let panelHeight = self.panel.height()
  if picker.panelWidth.isSome: panelWidth = picker.panelWidth.get()
  if panelPosition == "auto":
    if picker.screenTop() + picker.height() + panelHeight <= scr.height: panelPosition = "down"
    elif picker.screenTop() + picker.height() - panelHeight > 0: panelPosition = "up"
    elif picker.screenTop() + picker.height() / 2 <= scr.height / 2: panelPosition = "down"
    else: panelPosition = "up"
  if panelOrigin == "auto":
    panelOrigin = if picker.screenLeft() + panelWidth > scr.width: "right" else: "left"
  if panelPosition == "down": self.panelContainer.addClass("position-down")
  elif panelPosition == "up": self.panelContainer.addClass("position-up")
  self.panelContainer.syncComponentValidation()
  self.panel.validateNow()
  self.panelContainer.validateNow()
  var marginTop, horizontalPadding, verticalPadding, borderSize = 0.0
  let st = self.panelContainer.style
  if not st.isNil:
    marginTop = st.marginTop.get(0.0)
    horizontalPadding = st.paddingLeft.get(0.0) + st.paddingRight.get(0.0)
    verticalPadding = st.paddingTop.get(0.0) + st.paddingBottom.get(0.0)
    borderSize = st.borderTopSize.get(st.borderSize.get(0.0))
  if self.panelFiller.isNil:
    self.panelFiller = newComponent()
    self.panelFiller.addClass("item-picker-panel-filler")
    self.panelFiller.includeInLayout = false
    self.panelFiller.height = borderSize
    discard self.panelContainer.addComponent(self.panelFiller)
  var offset = 0.0
  if panelOrigin == "left" and not st.isNil and st.borderRadiusTopRight.isSome:
    offset = st.borderRadiusTopRight.get()
  elif panelOrigin == "right" and not st.isNil and st.borderRadiusTopLeft.isSome:
    offset = st.borderRadiusTopLeft.get() - 1
  self.panelFiller.width = panelWidth - picker.width() - offset + 1
  var useFiller = true
  if not self.panelFiller.style.isNil and self.panelFiller.style.hidden.get(false): useFiller = false
  if useFiller and self.panelFiller.width() > 0: self.panelFiller.show() else: self.panelFiller.hide()
  self.panel.width = panelWidth - horizontalPadding
  let selfRef = self
  if panelOrigin == "left":
    if panelWidth > picker.width(): self.panelContainer.addClass("extended-right")
    toolkitMod.callLater(proc() =
      selfRef.panelContainer.left = picker.screenLeft()
      selfRef.panelFiller.left = picker.width() - borderSize)
  elif panelOrigin == "right":
    if panelWidth > picker.width(): self.panelContainer.addClass("extended-left")
    toolkitMod.callLater(proc() =
      selfRef.panelContainer.left = picker.screenLeft() + picker.width() - panelWidth
      selfRef.panelFiller.left = borderSize + offset)
  if panelPosition == "down":
    self.panelContainer.top = picker.screenTop() + picker.height() + marginTop
    self.panelFiller.top = 0
  elif panelPosition == "up":
    self.panelContainer.top = picker.screenTop() - self.panelContainer.height() - marginTop
    self.panelFiller.top = panelHeight + (verticalPadding - borderSize)

var itemPickerScreenListeners: seq[(ItemPickerBuilder, proc(e: MouseEvent))]

proc showPanel*(self: ItemPickerBuilder) =
  if self.panel.isNil or self.panelContainer.isNil or self.picker.isPanelOpen: return
  let picker = self.picker
  picker.isPanelOpen = true
  self.handler.pausePanelEvents()
  picker.addClass("selected", true, true)
  if picker.hasClass("rounded"): self.panelContainer.addClass("rounded")
  self.panelContainer.styleNames = picker.styleNames
  self.handler.onPanelShown()
  self.panelContainer.addClass(self.cssNameOf() & "-panel", true, true)
  discard screen.instance().addComponent(self.panelContainer)
  self.panelContainer.syncComponentValidation()
  self.panel.validateNow()
  self.panelContainer.validateNow()
  let selfRef = self
  toolkitMod.callLater(proc() = selfRef.positionPanel())
  self.positionPanel()
  if picker.animatable: self.panelContainer.fadeIn()
  let l = proc(e: MouseEvent) = selfRef.onScreenMouseDown(e)
  itemPickerScreenListeners.add (self, l)
  screen.instance().registerEvent(EventMouseDown, l)
  self.handler.resumePanelEvents()

proc hidePanel*(self: ItemPickerBuilder) =
  if not self.picker.isPanelOpen: return
  self.picker.isPanelOpen = false
  self.handler.onPanelHidden()
  self.picker.removeClass("selected", true, true)
  discard screen.instance().removeComponent(self.panelContainer, false)
  var keep: seq[(ItemPickerBuilder, proc(e: MouseEvent))]
  for (b, l) in itemPickerScreenListeners:
    if b == self: screen.instance().unregisterEvent(EventMouseDown, l) else: keep.add (b, l)
  itemPickerScreenListeners = keep

method create*(self: ItemPickerBuilder) =
  let defaultRenderer = newDefaultItemPickerRenderer()
  defaultRenderer.id = "itemPickerRenderer"
  discard self.picker.addComponent(defaultRenderer)
  self.panelContainer.addClass("item-picker-container")

method addComponent*(self: ItemPickerBuilder, child: Component): Component =
  if child.id == "itemPickerRenderer" or child.id == "item-picker-renderer" or child.hasClass("item-picker-renderer"):
    if not self.renderer.isNil:
      discard self.picker.removeComponent(self.renderer)
      for (t, l) in self.triggerListeners: t.unregisterEvent(EventMouseDown, l)
      self.triggerListeners.setLen(0)
      self.triggerTargets.setLen(0)
    child.id = "itemPickerRenderer"
    self.renderer = child
    self.handler.renderer = child
    self.registerTriggerEvents()
    return nil          # fall through: the picker adds the renderer as a normal child
  child.addClass("item-picker-data")
  self.panel = child
  self.handler.panel = child
  discard self.panelContainer.addComponent(child)
  self.registerPanelEvents()
  child

proc initItemPickerBuilder*(result: ItemPickerBuilder, ip: ItemPicker) =
  ## Haxe ItemPickerBuilder constructor body (sub-class builders call this = `super()`)
  result.picker = ip
  result.component = ip
  result.panelContainer = newBox()
  result.handler = if ip.handlerFactory.isNil: ItemPickerHandler() else: ip.handlerFactory()
  result.handler.builder = result
  result.handler.picker = ip
  let selfRef = result
  ip.registerEvent(EventMouseDown, proc(e: MouseEvent) = ip.focus = true)
  ip.registerEvent(EventResize, proc(e: UIEvent) =
    if ip.isPanelOpen: selfRef.positionPanel())

proc newItemPickerBuilder*(ip: ItemPicker): ItemPickerBuilder =
  result = ItemPickerBuilder()
  initItemPickerBuilder(result, ip)

# ---------------------------------------------------------------- component API
method addComponentAt*(self: ItemPickerBuilder, child: Component, index: int): Component =
  nil

proc builderOf(self: ItemPicker): ItemPickerBuilder = ItemPickerBuilder(self.compositeBuilder)

proc showPanel*(self: ItemPicker) = self.builderOf.showPanel()
proc hidePanel*(self: ItemPicker) = self.builderOf.hidePanel()

proc panelSelectionEvent*(self: ItemPicker): string = self.panelSelectionEventName
proc `panelSelectionEvent=`*(self: ItemPicker, value: string) =
  self.panelSelectionEventName = value
  let b = self.builderOf
  if not b.isNil and not b.panel.isNil: b.registerPanelEvents()

proc dataSource*(self: ItemPicker): DataSource[Variant] =
  if self.dataSourceVal.isNil:
    self.dataSourceVal = newArrayDataSource[Variant]()
    self.builderOf.handler.applyDataSource(self.dataSourceVal)
  self.dataSourceVal

proc `dataSource=`*(self: ItemPicker, ds: DataSource[Variant]) =
  self.dataSourceVal = ds
  self.builderOf.handler.applyDataSource(ds)

proc setupItemPicker*(result: ItemPicker, typeNames: varargs[string]) =
  ## Haxe ItemPicker constructor (call from sub-class constructors = `super()`)
  result.layoutFactory = proc(): Layout = ItemPickerLayout()
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder =
    let ip = ItemPicker(c)
    if ip.builderFactory.isNil: newItemPickerBuilder(ip) else: ip.builderFactory(ip)
  result.initInteractiveComponent()
  if typeNames.len > 0: result.addTypeClasses(typeNames)
  else: result.addTypeClasses("ItemPicker", "InteractiveComponent")

proc newItemPicker*(): ItemPicker =
  result = ItemPicker(selectionType: "dropPanel", panelPosition: "auto", panelOrigin: "auto",
                      panelWidth: none(float), panelSelectionEventName: "change")
  setupItemPicker(result)
