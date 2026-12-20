## Slide-out drawer docked to a screen edge (port of haxe.ui.containers.SideBar).
## Content of the other root components is either shifted or squashed while the bar is open.
## (Haxe drives this with CSS keyframes; here a 300ms ease-out timer tween reaches the same end states.)

import std/[options, tables, times, math]
import ../core/component
export component
import ../core/screen
import ../core/composite_builder
import ../containers/box
import ../util/timer
import ../call_later
import ../events/ui_event
import ../events/mouse_event

type
  SideBar* = ref object of Box
    methodVal*: string          ## "shift" | "squash"
    modalVal*: bool
    positionVal*: string
    overlay*: Component
    lastMethod: string
    saved: Table[Component, tuple[left, top, width, height: float]]
    tween: Timer
    resizeCb: proc(e: UIEvent) {.closure.}

  SideBarBuilder* = ref object of CompositeBuilder

var gActiveSideBar*: SideBar = nil

const TweenMs = 300.0

proc newSideBar*(): SideBar
proc showSideBar*(self: SideBar)
proc hideSideBar*(self: SideBar)

proc position*(self: SideBar): string = self.positionVal
proc `position=`*(self: SideBar, value: string) =
  if self.positionVal == value: return
  if self.positionVal.len > 0: self.removeClass(":" & self.positionVal)
  self.positionVal = value
  self.addClass(":" & value)
proc `method`*(self: SideBar): string = self.methodVal
proc `method=`*(self: SideBar, v: string) = self.methodVal = v
proc modal*(self: SideBar): bool = self.modalVal
proc `modal=`*(self: SideBar, v: bool) = self.modalVal = v

proc startPos(self: SideBar): (float, float) =
  let s = screen.instance()
  case self.positionVal
  of "left": (-self.componentWidth(), self.top)
  of "right": (s.width, self.top)
  of "top": (self.left, -self.componentHeight())
  else: (self.left, s.height)

proc endPos(self: SideBar): (float, float) =
  let s = screen.instance()
  case self.positionVal
  of "left": (0.0, self.top)
  of "right": (s.width - self.componentWidth(), self.top)
  of "top": (self.left, 0.0)
  else: (self.left, s.height - self.componentHeight())

proc isVertical(self: SideBar): bool = self.positionVal in ["top", "bottom"]

proc stopTween(self: SideBar) =
  if not self.tween.isNil:
    self.tween.stop()
    self.tween = nil

proc runTween(self: SideBar, onStep: proc(t: float) {.closure.}, onDone: proc() {.closure.}) =
  self.stopTween()
  let startTime = epochTime()
  let selfRef = self
  self.tween = newTimer(16, proc() =
    let raw = min(1.0, ((epochTime() - startTime) * 1000.0) / TweenMs)
    let t = 1.0 - pow(1.0 - raw, 3.0)           # ease-out
    onStep(t)
    if raw >= 1.0:
      selfRef.stopTween()
      if not onDone.isNil: onDone())

proc affectedRoots(self: SideBar): seq[Component] =
  for r in screen.instance().rootComponents:
    if r == Component(self) or r == self.overlay or r.hidden: continue
    if r of SideBar: continue
    if r.percentWidth.isNone and r.percentHeight.isNone: continue
    result.add r

proc showModalOverlay(self: SideBar) =
  if self.overlay.isNil:
    self.overlay = newComponent()
    self.overlay.id = "sidebar-modal-background"
    self.overlay.addClass("sidebar-modal-background")
    self.overlay.percentWidth = some(100.0)
    self.overlay.percentHeight = some(100.0)
    discard screen.instance().addComponent(self.overlay)
    self.overlay.registerEvent(EventClick, proc(e: MouseEvent) =
      if not gActiveSideBar.isNil: gActiveSideBar.hideSideBar())
  let roots = screen.instance().rootComponents
  let iBar = roots.find(Component(self))
  let iOv = roots.find(self.overlay)
  if iBar != -1 and iOv != -1:
    # overlay directly beneath the bar, above everything else
    let target = if iOv > iBar: iBar else: iBar - 1
    discard screen.instance().setComponentIndex(self.overlay, max(0, target))
  self.overlay.show()

proc restoreContent(self: SideBar) =
  for r, b in self.saved:
    r.left = b.left
    r.top = b.top
    r.restorePercentSizes()
    # drop the explicit size set while squashed so the restored percent size takes effect again
    if r.percentWidth.isSome: r.userWidth = none(float); r.compWidth = none(float)
    if r.percentHeight.isSome: r.userHeight = none(float); r.compHeight = none(float)
    screen.instance().resizeRootComponent(r)      # root components are sized by the screen, not by a parent layout
    r.invalidateComponentLayout()
  self.saved.clear()

proc showSideBar*(self: SideBar) =
  if gActiveSideBar == self: return
  let scr = screen.instance()
  var inRoots = Component(self) in scr.rootComponents
  if not inRoots:
    if self.modalVal: self.showModalOverlay()
    discard scr.addComponent(self)
  elif self.modalVal: self.showModalOverlay()
  self.hidden = false
  self.syncComponentValidation()
  # another bar is open: close it immediately (Haxe animates it out while this one comes in)
  let prev = gActiveSideBar
  if not prev.isNil and prev != self:
    prev.stopTween()
    prev.restoreContent()
    prev.hidden = true
    if not prev.overlay.isNil: prev.overlay.hide()
  self.lastMethod = self.methodVal
  let (sx, sy) = self.startPos()
  self.left = sx
  self.top = sy
  let (ex, ey) = self.endPos()
  self.saved = initTable[Component, tuple[left, top, width, height: float]]()
  let roots = self.affectedRoots()
  var bounds: seq[tuple[left, top, width, height: float]]
  for r in roots:
    self.saved[r] = (r.left, r.top, r.componentWidth(), r.componentHeight())   # measured while percent sizes still resolve
    r.cachePercentSizes()
  let w = self.componentWidth()
  let h = self.componentHeight()
  let squash = self.methodVal == "squash"
  let selfRef = self
  gActiveSideBar = self
  self.runTween(proc(t: float) =
    selfRef.left = sx + (ex - sx) * t
    selfRef.top = sy + (ey - sy) * t
    for r in roots:
      let o = selfRef.saved[r]
      case selfRef.positionVal
      of "left":
        r.left = o.left + w * t
        if squash: r.width = o.width - w * t
      of "right":
        r.left = o.left
        if squash: r.width = o.width - w * t
        else: r.left = o.left - w * t
      of "top":
        r.top = o.top + h * t
        if squash: r.height = o.height - h * t
      else:
        if squash: r.height = o.height - h * t
        else: r.top = o.top - h * t, nil)

proc hideSideBar*(self: SideBar) =
  if gActiveSideBar != self and not gActiveSideBar.isNil:
    gActiveSideBar.hideSideBar()
    return
  if gActiveSideBar.isNil: return
  let (sx, sy) = (self.left, self.top)
  let (hx, hy) = self.startPos()
  let selfRef = self
  var contentFrom: Table[Component, tuple[left, top, width, height: float]]
  for r, o in self.saved:
    contentFrom[r] = (r.left, r.top, r.componentWidth(), r.componentHeight())
  gActiveSideBar = nil
  if self.modalVal and not self.overlay.isNil: self.overlay.hide()
  self.runTween(proc(t: float) =
    selfRef.left = sx + (hx - sx) * t
    selfRef.top = sy + (hy - sy) * t
    for r, o in selfRef.saved:
      let f = contentFrom[r]
      r.left = f.left + (o.left - f.left) * t
      r.top = f.top + (o.top - f.top) * t,
    proc() =
      selfRef.restoreContent()
      selfRef.hidden = true)

method show*(self: SideBarBuilder): bool =
  showSideBar(SideBar(self.component))
  true

method hide*(self: SideBarBuilder): bool =
  hideSideBar(SideBar(self.component))
  true

method onReady*(self: SideBar) =
  procCall self.Box.onReady()
  let closeButton = findComponent[Component](self, "closeSideBar")
  if not closeButton.isNil:
    let selfRef = self
    closeButton.registerEvent(EventClick, proc(e: MouseEvent) = selfRef.hideSideBar())

proc newSideBar*(): SideBar =
  result = SideBar(methodVal: "shift", modalVal: false, saved: initTable[Component, tuple[left, top, width, height: float]]())
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder = SideBarBuilder(component: c)
  result.initComponent("SideBar", "Box")
  result.addTypeClasses("SideBar", "Box")
  Box(result).registerBoxBehaviours()
  result.hidden = true
  result.position = "left"
  let selfRef = result
  selfRef.resizeCb = proc(e: UIEvent) =
    if gActiveSideBar == selfRef:
      let (ex, ey) = selfRef.endPos()
      selfRef.left = ex
      selfRef.top = ey
  screen.instance().registerEvent(EventResize, selfRef.resizeCb)
