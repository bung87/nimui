## Tooltip coordinator (faithful port of haxe.ui.tooltips.ToolTipManager): delayed show on hover,
## restart on mouse move, regions, follow-mouse, fade, custom renderers, screen-edge flipping.

import std/[options, tables]
import ../core/component
export component
import ../core/screen
import ../core/item_renderer as irMod
import ../containers/box
import ../components/label
import ../geom/rectangle
import ../util/variant
import ../util/timer
import ../call_later
import ../events/mouse_event
import ../tooltips/tooltip_options
import ./tooltip
export tooltip_options

const PriorityLow = -100
const PriorityLowest = -1000

type
  ToolTipManager* = ref object of IToolTipManager
    defaultDelay*: int
    defaultRenderer*: ItemRenderer
    fade*: bool
    followMouse*: bool
    lastMouseX*, lastMouseY*: float
    toolTipOptions: Table[Component, ToolTipOptions]
    toolTipRegions: seq[ToolTipRegionOptions]
    currentRegion: ToolTipRegionOptions
    currentComponent: Component
    delayTimer: Timer
    toolTip: ToolTip
    toolTipContents: ItemRenderer
    onTargetOver, onTargetOut, onTargetMove, onScreenMove, onScreenDown, onRegionMove: proc(e: MouseEvent) {.closure.}

var gToolTipManagerInstance: ToolTipManager = nil

proc stopTimer(self: ToolTipManager) =
  if not self.delayTimer.isNil:
    self.delayTimer.stop()
    self.delayTimer = nil

proc hideCurrentToolTip*(self: ToolTipManager) =
  if not self.toolTip.isNil:
    if self.fade: self.toolTip.fadeOut() else: self.toolTip.hide()
  screen.instance().unregisterEvent(EventMouseDown, self.onScreenDown)

proc positionToolTip(self: ToolTipManager, left: Option[float] = none(float), top: Option[float] = none(float)) =
  if self.toolTip.isNil: return
  var x = self.toolTip.marginLeft()
  var y = self.toolTip.marginTop()
  x += (if left.isNone: self.lastMouseX else: left.get())
  y += (if top.isNone: self.lastMouseY else: top.get())
  let w = self.toolTip.width()
  let h = self.toolTip.height()
  if x + w > screen.instance().width: x = x - w
  if y + h > screen.instance().height: y = self.lastMouseY - h - (self.toolTip.marginTop() / 2)
  self.toolTip.left = x
  self.toolTip.top = y

proc createToolTip(self: ToolTipManager) =
  if self.toolTip.isNil: self.toolTip = newToolTip()

proc createToolTipRenderer(self: ToolTipManager, options: ToolTipOptions): ItemRenderer =
  if not options.renderer.isNil: return options.renderer
  if not self.defaultRenderer.isNil: return self.defaultRenderer
  if not self.toolTipContents.isNil: return self.toolTipContents
  self.toolTipContents = newItemRenderer()
  let lbl = newLabel()
  lbl.id = "text"
  discard self.toolTipContents.addComponent(lbl)
  self.toolTipContents

proc presentToolTip(self: ToolTipManager, options: ToolTipOptions, at: Option[(float, float)]) =
  ## shared tail of showToolTipForComponent / ForRegion / At
  self.createToolTip()
  self.toolTip.hide()
  let renderer = self.createToolTipRenderer(options)
  if self.toolTip.childComponents.len == 0 or self.toolTip.childComponents[0] != Component(renderer):
    if self.toolTip.childComponents.len > 0: discard self.toolTip.removeComponentAt(0, false)
    discard self.toolTip.addComponent(renderer)
  renderer.data = options.tipData
  discard screen.instance().addComponent(self.toolTip)
  discard screen.instance().setComponentIndex(self.toolTip, screen.instance().rootComponents.len - 1)
  self.toolTip.validateNow()
  if at.isSome: self.positionToolTip(some(at.get()[0]), some(at.get()[1]))
  else: self.positionToolTip()
  let selfRef = self
  callLater(proc() =
    if not selfRef.toolTip.isNil:      # could have been destroyed meanwhile
      if selfRef.fade: selfRef.toolTip.fadeIn() else: selfRef.toolTip.show())
  screen.instance().registerEvent(EventMouseDown, self.onScreenDown)

proc stopCurrent(self: ToolTipManager) =
  if not self.currentComponent.isNil:
    self.currentComponent.unregisterEvent(EventMouseOut, self.onTargetOut)
    self.currentComponent = nil
  self.stopTimer()
  screen.instance().unregisterEvent(EventMouseMove, self.onScreenMove)

proc showToolTipForComponent(self: ToolTipManager, component: Component) =
  if component.isNil: return
  if component.isDisposed or component.behaviours.isNil:    # disposed between the hover and the delay timer
    self.toolTipOptions.del(component)
    self.stopCurrent()
    return
  if component.disabled or component.hidden:
    self.stopCurrent()
    return
  if not self.toolTipOptions.hasKey(component):
    self.stopCurrent()
    return
  self.presentToolTip(self.toolTipOptions[component], none((float, float)))

proc showToolTipForRegion(self: ToolTipManager, region: ToolTipRegionOptions) =
  let opts = ToolTipOptions(tipData: region.tipData, renderer: region.renderer)
  self.presentToolTip(opts, some((self.lastMouseX, self.lastMouseY)))

proc showToolTipAt*(self: ToolTipManager, left, top: float, options: ToolTipOptions) =
  self.presentToolTip(options, some((left, top)))

proc startTimer(self: ToolTipManager) =
  let selfRef = self
  self.delayTimer = delay(proc() =
    selfRef.delayTimer = nil
    if not selfRef.currentRegion.isNil: selfRef.showToolTipForRegion(selfRef.currentRegion)
    elif not selfRef.currentComponent.isNil: selfRef.showToolTipForComponent(selfRef.currentComponent)
  , self.defaultDelay)

proc reset*(self: ToolTipManager) =
  if not self.toolTip.isNil: discard screen.instance().removeComponent(self.toolTip)
  self.toolTip = nil
  self.toolTipContents = nil

proc pointerEventsNone(c: Component): bool =
  not c.isNil and not c.style.isNil and c.style.pointerEvents.isSome and c.style.pointerEvents.get() == "none"

proc wire(self: ToolTipManager) =
  let selfRef = self
  self.onTargetOver = proc(event: MouseEvent) =
    let target = Component(event.target)
    if pointerEventsNone(selfRef.currentComponent):
      if selfRef.currentComponent == target or selfRef.currentComponent.containsComponent(target): return
    if not selfRef.toolTip.isNil: selfRef.toolTip.hide()
    event.canceled = true
    selfRef.stopCurrent()
    selfRef.lastMouseX = event.screenX; selfRef.lastMouseY = event.screenY
    selfRef.currentComponent = target
    target.registerEvent(EventMouseOut, selfRef.onTargetOut, PriorityLow)
    target.registerEvent(EventMouseMove, selfRef.onTargetMove, PriorityLow)
    screen.instance().registerEvent(EventMouseMove, selfRef.onScreenMove, PriorityLow)
    selfRef.startTimer()
  self.onTargetMove = proc(event: MouseEvent) =
    selfRef.lastMouseX = event.screenX; selfRef.lastMouseY = event.screenY
    if not selfRef.toolTip.isNil and not selfRef.toolTip.hidden:
      if selfRef.followMouse: selfRef.positionToolTip()
      return
    selfRef.stopTimer()
    selfRef.startTimer()
  self.onTargetOut = proc(event: MouseEvent) =
    if pointerEventsNone(selfRef.currentComponent):
      if Component(event.target).hitTest(event.screenX, event.screenY): return
    selfRef.stopCurrent()
    selfRef.hideCurrentToolTip()
  self.onScreenMove = proc(event: MouseEvent) =
    selfRef.lastMouseX = event.screenX; selfRef.lastMouseY = event.screenY
  self.onScreenDown = proc(event: MouseEvent) = selfRef.hideCurrentToolTip()
  self.onRegionMove = proc(event: MouseEvent) =
    selfRef.lastMouseX = event.screenX; selfRef.lastMouseY = event.screenY
    var found = false
    for region in selfRef.toolTipRegions:
      let r = newRectangle(region.left, region.top, region.width, region.height)
      if r.containsPoint(event.screenX, event.screenY):
        found = true
        if selfRef.currentRegion != region:
          if not selfRef.currentRegion.isNil: selfRef.hideCurrentToolTip()
          selfRef.currentRegion = region
          selfRef.stopTimer()
          selfRef.startTimer()
        elif not selfRef.toolTip.isNil and selfRef.followMouse:
          selfRef.positionToolTip(some(event.screenX), some(event.screenY))
        break
    if not found:
      if not selfRef.currentRegion.isNil:
        selfRef.stopTimer()
        selfRef.hideCurrentToolTip()
      selfRef.currentRegion = nil

proc addTooltip*(self: ToolTipManager, target: Component, options: ToolTipOptions)
proc removeTooltip*(self: ToolTipManager, target: Component)

proc instance*(): ToolTipManager =
  if gToolTipManagerInstance.isNil:
    gToolTipManagerInstance = ToolTipManager(defaultDelay: 500, fade: true, followMouse: false,
                                             toolTipOptions: initTable[Component, ToolTipOptions](),
                                             toolTipRegions: @[])
    gToolTipManagerInstance.wire()
    gToolTipManager = gToolTipManagerInstance
    gToolTipRegisterHook = proc(comp: RootRef, tipData: Variant, renderer: RootRef) =
      gToolTipManagerInstance.addTooltip(cast[Component](comp), ToolTipOptions(tipData: tipData,
        renderer: (if renderer.isNil: nil else: cast[ItemRenderer](renderer))))
    gComponentDisposeHook = proc(c: Component) =
      # a disposed component must not stay in toolTipOptions (leak) nor be the target of a pending delay timer
      let m = gToolTipManagerInstance
      if m.toolTipOptions.hasKey(c) or m.currentComponent == c: m.removeTooltip(c)
    gToolTipUnregisterHook = proc(comp: RootRef) = gToolTipManagerInstance.removeTooltip(cast[Component](comp))
    gToolTipRendererHook = proc(comp: RootRef, renderer: RootRef) =
      let c = cast[Component](comp)
      if gToolTipManagerInstance.toolTipOptions.hasKey(c):
        gToolTipManagerInstance.toolTipOptions[c].renderer = (if renderer.isNil: nil else: cast[ItemRenderer](renderer))
  gToolTipManagerInstance

proc registerTooltipRegion*(self: ToolTipManager, options: ToolTipRegionOptions): ToolTipRegionOptions =
  if options notin self.toolTipRegions: self.toolTipRegions.insert(options, 0)
  if self.toolTipRegions.len > 0 and not screen.instance().hasEvent(EventMouseMove, self.onRegionMove):
    screen.instance().registerEvent(EventMouseMove, self.onRegionMove, PriorityLowest)
  options

proc unregisterTooltipRegion*(self: ToolTipManager, options: ToolTipRegionOptions) =
  let i = self.toolTipRegions.find(options)
  if i >= 0: self.toolTipRegions.delete(i)
  if self.toolTipRegions.len == 0:
    screen.instance().unregisterEvent(EventMouseMove, self.onRegionMove)
    if self.currentRegion == options:
      self.currentRegion = nil
      self.stopTimer()
      self.hideCurrentToolTip()

proc addTooltip*(self: ToolTipManager, target: Component, options: ToolTipOptions) =
  if self.toolTipOptions.hasKey(target): return
  var opts = options
  if opts.tipData.isNull: opts.tipData = toVariant(target.behaviours.get("tooltip").toString())   # Haxe: { text: target.tooltip }
  self.toolTipOptions[target] = opts
  target.registerEvent(EventMouseOver, self.onTargetOver, PriorityLow)

proc removeTooltip*(self: ToolTipManager, target: Component) =
  target.unregisterEvent(EventMouseOver, self.onTargetOver)
  target.unregisterEvent(EventMouseOut, self.onTargetOut)
  target.unregisterEvent(EventMouseMove, self.onTargetMove)
  self.toolTipOptions.del(target)
  if self.currentComponent == target:
    self.stopCurrent()
    self.hideCurrentToolTip()

proc getTooltipOptions*(self: ToolTipManager, target: Component): Option[ToolTipOptions] =
  if self.toolTipOptions.hasKey(target): some(self.toolTipOptions[target]) else: none(ToolTipOptions)

method registerTooltip*(mgr: IToolTipManager, comp: RootRef, tipData: Variant, renderer: RootRef = nil) =
  let c = cast[Component](comp)
  let r = if renderer.isNil: nil else: cast[ItemRenderer](renderer)
  ToolTipManager(mgr).addTooltip(c, ToolTipOptions(tipData: tipData, renderer: r))

method unregisterTooltip*(mgr: IToolTipManager, comp: RootRef) =
  ToolTipManager(mgr).removeTooltip(cast[Component](comp))

method updateTooltipRenderer*(mgr: IToolTipManager, comp: RootRef, renderer: RootRef) =
  let c = cast[Component](comp)
  let r = if renderer.isNil: nil else: cast[ItemRenderer](renderer)
  if ToolTipManager(mgr).toolTipOptions.hasKey(c):
    ToolTipManager(mgr).toolTipOptions[c].renderer = r

proc setInstance*(m: ToolTipManager) =
  gToolTipManagerInstance = m
  gToolTipManager = m          # the IToolTipManager component_base talks to (nil resets it until the next instance())
