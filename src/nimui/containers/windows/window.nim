## Desktop-style window with title bar, drag, edge resizing, minimise/maximise/close and its WindowManager
## (port of haxe.ui.containers.windows.Window + WindowManager; both live here because they reference each other).

import std/[options, tables, math]
import ../../core/component
export component
import ../../core/composite_builder
import ../../core/screen
import ../../containers/vbox
import ../../components/image
import ../../components/label
import ../../geom/rectangle
import ../../geom/point
import ../../geom/slice9
import ../../layouts/vertical_layout
import ../../layouts/absolute_layout
import ../../layouts/layout as layoutMod
import ../../dragdrop/drag_manager
import ../../macros/draggable_macros
import ../../events/events
import ../../events/event_type
import ../../events/mouse_event
import ../../events/ui_event
import ../../util/event_map
import ../../util/variant
import ../../behaviours/behaviour
import ../../behaviours/data_behaviour
import ./window_title
import ./window_footer
import ./window_event
export window_title, window_footer, window_event

type
  WindowManager* = ref object
    topMostWindow*: Window
    openMaximized*: bool
    containerVal: Component
    events: EventMap
    nextWindowPos: Point
    windowResetPos: int
    originalBounds: Table[Component, Rectangle]

  Window* = ref object of VBox
    resizable*: bool
    minimumResizeWidth*, minimumResizeHeight*, maximumResizeWidth*, maximumResizeHeight*: float
    windowManagerVal*: WindowManager

  WindowBuilder* = ref object of CompositeBuilder
    wrapper*: VBox
    title*: WindowTitle
    content*: VBox
    footer*: WindowFooter
    resizeN, resizeE, resizeS, resizeW: bool
    tolerance: float
    downPoint: Point
    downCb, moveCb, outCb: proc(e: MouseEvent) {.closure.}
    screenMoveCb, screenUpCb: proc(e: MouseEvent) {.closure.}

  WindowButtonBehaviour* = ref object of DataBehaviour
    buttonId*: string
  WindowMaximizedBehaviour* = ref object of DataBehaviour
  WindowMinimizedBehaviour* = ref object of DataBehaviour

makeDraggable(Window)

const SizeClasses = ["size-nw", "size-n", "size-ne", "size-w", "size-e", "size-sw", "size-s", "size-se"]

proc newWindow*(titleText: string = "Window"): Window

proc builderOf*(self: Window): WindowBuilder = WindowBuilder(self.compositeBuilder)

proc minimizable*(self: Window): bool = self.behaviours.get("minimizable").toBool()
proc `minimizable=`*(self: Window, v: bool) = self.behaviours.set("minimizable", toVariant(v))
proc collapsable*(self: Window): bool = self.behaviours.get("collapsable").toBool()
proc `collapsable=`*(self: Window, v: bool) = self.behaviours.set("collapsable", toVariant(v))
proc maximizable*(self: Window): bool = self.behaviours.get("maximizable").toBool()
proc `maximizable=`*(self: Window, v: bool) = self.behaviours.set("maximizable", toVariant(v))
proc closable*(self: Window): bool = self.behaviours.get("closable").toBool()
proc `closable=`*(self: Window, v: bool) = self.behaviours.set("closable", toVariant(v))
proc maximized*(self: Window): bool = self.behaviours.get("maximized").toBool()
proc `maximized=`*(self: Window, v: bool) = self.behaviours.set("maximized", toVariant(v))
proc minimized*(self: Window): bool = self.behaviours.get("minimized").toBool()
proc `minimized=`*(self: Window, v: bool) = self.behaviours.set("minimized", toVariant(v))


# ------------------------------------------------------------------ WindowManager
var gWindowManager: WindowManager = nil

proc newWindowManager*(): WindowManager =
  ## an independent manager (HaxeUI: `new WindowManager()`), e.g. one per container
  WindowManager(events: newEventMap(), nextWindowPos: newPoint(0, 0), windowResetPos: 60,
                originalBounds: initTable[Component, Rectangle]())

proc instance*(): WindowManager =
  if gWindowManager.isNil: gWindowManager = newWindowManager()
  gWindowManager

proc registerEvent*(self: WindowManager, t: EventType[WindowEvent], listener: proc(e: WindowEvent) {.closure.}) =
  discard self.events.add(t, listener)
proc unregisterEvent*(self: WindowManager, t: EventType[WindowEvent], listener: proc(e: WindowEvent) {.closure.}) =
  discard self.events.remove(t, listener)
proc dispatch*(self: WindowManager, e: WindowEvent, window: Window) =
  e.targetRef = ComponentRoot(window)
  self.events.invoke(eventType[WindowEvent](e.`type`), e, ComponentRoot(window))

proc window*(e: WindowEvent): Window = Window(e.target)

proc container*(self: WindowManager): Component = self.containerVal
proc `container=`*(self: WindowManager, c: Component) =
  self.containerVal = c
  c.layout = newAbsoluteLayout()

proc windows*(self: WindowManager): seq[Window] =
  if self.containerVal.isNil:
    for c in screen.instance().rootComponents:
      if c of Window: result.add Window(c)
  else:
    for c in self.containerVal.childComponents:
      if c of Window: result.add Window(c)

proc areaSize(self: WindowManager): (float, float) =
  if self.containerVal.isNil: (screen.instance().width, screen.instance().height)
  else: (self.containerVal.width(), self.containerVal.height())

proc windowManager*(self: Window): WindowManager = self.windowManagerVal
proc `windowManager=`*(self: Window, wm: WindowManager) = self.windowManagerVal = wm

proc bringToFront*(self: WindowManager, window: Window) =
  if self.topMostWindow == window:
    if not window.maximized: window.addClass("window-active", true, true)
    return
  if not self.topMostWindow.isNil:
    self.topMostWindow.removeClass("window-active", true, true)
    self.dispatch(newWindowEvent(EventWindowDeactivated), self.topMostWindow)
  if self.containerVal.isNil:
    discard screen.instance().setComponentIndex(window, screen.instance().rootComponents.len - 1)
  else:
    self.containerVal.setComponentIndex(window, self.containerVal.numComponents - 1)
  self.topMostWindow = window
  if not window.maximized: window.addClass("window-active", true, true)
  self.dispatch(newWindowEvent(EventWindowActivated), window)

proc findPrevActivableWindow(self: WindowManager, window: Window): Window =
  let list = self.windows()
  let index = list.find(window)
  if index != -1:
    var i = index - 1
    while i >= 0:
      if not list[i].minimized:
        self.bringToFront(list[i])
        return list[i]
      dec i
  nil

proc activatePrevWindow(self: WindowManager, window: Window) =
  if window.isNil: return
  self.dispatch(newWindowEvent(EventWindowDeactivated), window)
  discard self.findPrevActivableWindow(window)

proc addWindow*(self: WindowManager, window: Window) =
  let windowMiddle = newPoint(window.left + (window.width() / 2), window.top + (window.height() / 2))
  if window.left == 0:
    window.left = self.nextWindowPos.x
    self.nextWindowPos.x += 30
  if window.top == 0:
    window.top = self.nextWindowPos.y
    self.nextWindowPos.y += 30
  let (cw, ch) = self.areaSize()
  if window.left + (window.width() / 2) > cw or window.top + (window.width() / 2) > ch:
    self.nextWindowPos.x = float(self.windowResetPos)
    self.nextWindowPos.y = 0
    if float(self.windowResetPos) + window.width() > cw: self.windowResetPos = -45
    self.windowResetPos += 60
  if windowMiddle.x > cw or windowMiddle.y > ch:
    window.left = 0
    window.top = 0
    self.nextWindowPos.x = 0
    self.nextWindowPos.y = 0
    self.windowResetPos = 60
  window.windowManager = self
  if self.containerVal.isNil: discard screen.instance().addComponent(window)
  else: discard self.containerVal.addComponent(window)
  self.dispatch(newWindowEvent(EventWindowAdded), window)
  self.bringToFront(window)
  window.fadeIn()

proc restoreWindow*(self: WindowManager, window: Window)
proc maximizeWindow*(self: WindowManager, window: Window, activate: bool = true)

proc maximizeAllWindows(self: WindowManager) =
  for w in self.windows():
    if not w.maximized: self.maximizeWindow(w, false)

proc restoreAllWindows(self: WindowManager) =
  for w in self.windows():
    if w.maximized and not w.minimized: self.restoreWindow(w)

proc maximizeWindow*(self: WindowManager, window: Window, activate: bool = true) =
  if window.maximized: return
  self.openMaximized = true
  self.originalBounds[window] = newRectangle(window.left, window.top, window.width(), window.height())
  let (cx, cy) = self.areaSize()
  window.left = 0
  window.top = 0
  window.width = cx
  window.height = cy
  window.maximized = true
  window.addClass("window-maximized")
  window.removeClass("window-active", true, true)
  let wrapper = findComponent[Component](window, "windowWrapper")
  if not wrapper.isNil: wrapper.addClass("window-maximized")
  self.dispatch(newWindowEvent(EventWindowMaximized), window)
  if activate: self.bringToFront(window)
  self.maximizeAllWindows()

proc minimizeWindow*(self: WindowManager, window: Window) =
  if window.minimized: return
  window.hide()
  window.minimized = true
  self.dispatch(newWindowEvent(EventWindowMinimized), window)
  if self.topMostWindow == window: self.activatePrevWindow(window)

proc restoreWindow*(self: WindowManager, window: Window) =
  if window.minimized:
    window.minimized = false
    window.show()
  elif window.maximized:
    self.openMaximized = false
    if not self.originalBounds.hasKey(window): return
    let b = self.originalBounds[window]
    window.left = b.left
    window.top = b.top
    window.width = b.width
    window.height = b.height
    window.maximized = false
    window.removeClass("window-maximized")
    let wrapper = findComponent[Component](window, "windowWrapper")
    if not wrapper.isNil: wrapper.removeClass("window-maximized")
    if window == self.topMostWindow: window.addClass("window-active", true, true)
    self.originalBounds.del(window)
    self.restoreAllWindows()
  self.dispatch(newWindowEvent(EventWindowRestored), window)

proc closeWindow*(self: WindowManager, window: Window): bool =
  let before = newWindowEvent(EventWindowBeforeClosed)
  self.dispatch(before, window)
  if before.canceled: return false
  let before2 = newWindowEvent(EventWindowBeforeClosed)
  window.dispatch(before2)
  if before2.canceled: return false
  let btn = findComponent[Image](window, "windowCloseButton")
  if not btn.isNil: btn.removeClass(":hover")
  let selfRef = self
  window.fadeOut(proc() =
    let prev = selfRef.findPrevActivableWindow(window)
    window.dispatch(newWindowEvent(EventWindowClosed))
    if selfRef.containerVal.isNil: discard screen.instance().removeComponent(window)
    else: discard selfRef.containerVal.removeComponent(window)
    selfRef.dispatch(newWindowEvent(EventWindowClosed), window)
    if selfRef.topMostWindow == window and not prev.isNil: selfRef.bringToFront(prev))
  true

proc reset*(self: WindowManager) =
  for w in self.windows():
    if self.containerVal.isNil: discard screen.instance().removeComponent(w)
    else: discard self.containerVal.removeComponent(w)
  self.containerVal = nil
  self.topMostWindow = nil
  self.openMaximized = false
  self.events = newEventMap()

# ------------------------------------------------------------------ Window properties
proc title*(self: Window): string =
  let label = findComponent[Label](self, "windowTitleLabel")
  if label.isNil: "" else: label.text
proc `title=`*(self: Window, v: string) =
  let label = findComponent[Label](self, "windowTitleLabel")
  if not label.isNil:
    label.text = v
    self.dispatch(newWindowEvent(EventWindowTitleChanged))

proc icon*(self: Window): Variant =
  let img = findComponent[Image](self, "windowTitleIcon")
  if img.isNil: newVariant() else: img.resource
proc `icon=`*(self: Window, v: Variant) =
  let img = findComponent[Image](self, "windowTitleIcon")
  if not img.isNil:
    img.resource = v
    img.show()

# ------------------------------------------------------------------ title buttons
proc syncTitleButton(win: Window, id: string, want: bool, onDown: proc(e: MouseEvent) {.closure.}) =
  let b = win.builderOf()
  if b.title.isNil: return
  var existing = findComponent[Image](b.title, id, false)
  if existing.isNil: existing = findComponent[Image](b.title.controlsContainer, id, false)
  if want and existing.isNil:
    existing = newImage()
    existing.id = id
    discard b.title.addComponent(existing)
    if not onDown.isNil: existing.registerEvent(EventMouseDown, onDown)
  elif not want and not existing.isNil:
    discard existing.parentComponent.removeComponent(existing)

method validateData*(self: WindowButtonBehaviour) =
  let win = Window(self.component)
  let want = self.value.toBool()
  case self.buttonId
  of "windowCloseButton":
    var btn: Image = nil
    syncTitleButton(win, self.buttonId, want, proc(e: MouseEvent) =
      e.canceled = true
      if not win.windowManager.isNil and win.windowManager.closeWindow(win):
        let b = findComponent[Image](win, "windowCloseButton")
        if not b.isNil: b.removeClass(":hover"))
  of "windowMinimizeButton":
    syncTitleButton(win, self.buttonId, want, proc(e: MouseEvent) =
      e.canceled = true
      let b = findComponent[Image](win, "windowMinimizeButton")
      if not b.isNil: b.removeClass(":hover")
      if not win.windowManager.isNil: win.windowManager.minimizeWindow(win))
  of "windowMaximizeButton":
    syncTitleButton(win, self.buttonId, want, proc(e: MouseEvent) =
      let b = findComponent[Image](win, "windowMaximizeButton")
      if not b.isNil: b.removeClass(":hover")
      if not win.windowManager.isNil:
        if win.maximized: win.windowManager.restoreWindow(win)
        else: win.windowManager.maximizeWindow(win))
  else:
    syncTitleButton(win, self.buttonId, want, nil)

method validateData*(self: WindowMaximizedBehaviour) =
  let win = Window(self.component)
  let b = win.builderOf()
  if b.title.isNil: return
  let max = findComponent[Image](b.title, "windowMaximizeButton")
  if not max.isNil:
    if self.value.toBool():
      win.dragInitiator = nil
      max.addClass("restore")
    else:
      win.dragInitiator = b.title
      max.removeClass("restore")
  let col = findComponent[Image](b.title, "windowCollapseButton")
  if not col.isNil:
    if self.value.toBool(): col.hide() else: col.show()

method validateData*(self: WindowMinimizedBehaviour) = discard

# ------------------------------------------------------------------ builder: structure + edge resizing
proc clearResize(b: WindowBuilder) =
  b.resizeN = false; b.resizeE = false; b.resizeS = false; b.resizeW = false
  if not b.wrapper.isNil: b.wrapper.removeClasses(SizeClasses)

proc enableDrag(win: Window) =
  let b = win.builderOf()
  if not b.title.isNil and not win.draggable and not win.maximized: win.dragInitiator = b.title

proc onWindowMouseDown(win: Window, e: MouseEvent) =
  let b = win.builderOf()
  if win.windowManager.isNil: return
  b.downPoint.x = e.screenX
  b.downPoint.y = e.screenY
  win.windowManager.bringToFront(win)
  if b.resizeN or b.resizeE or b.resizeS or b.resizeW:
    e.canceled = true
    win.unregisterEvent(EventMouseDown, b.downCb)
    win.unregisterEvent(EventMouseMove, b.moveCb)
    win.unregisterEvent(EventMouseOut, b.outCb)
    screen.instance().registerEvent(EventMouseMove, b.screenMoveCb)
    screen.instance().registerEvent(EventMouseUp, b.screenUpCb)

proc onScreenMouseMove(win: Window, e: MouseEvent) =
  let b = win.builderOf()
  if not win.resizable: return
  let dx = e.screenX - b.downPoint.x
  let dy = e.screenY - b.downPoint.y
  let minW = max(win.minimumResizeWidth, 1.0)
  let minH = max(win.minimumResizeHeight, 1.0)
  let prevW = win.width()
  if b.resizeE:
    win.width = max(win.width() + dx, minW)
    if win.maximumResizeWidth >= 1: win.width = min(win.width(), win.maximumResizeWidth)
    win.syncComponentValidation()
    b.downPoint.x -= prevW - win.width()
  elif b.resizeW:
    win.width = max(win.width() - dx, minW)
    if win.maximumResizeWidth >= 1: win.width = min(win.width(), win.maximumResizeWidth)
    win.syncComponentValidation()
    win.left = win.left + (prevW - win.width())
    b.downPoint.x += prevW - win.width()
  let prevH = win.height()
  if b.resizeS:
    win.height = max(win.height() + dy, minH)
    if win.maximumResizeHeight >= 1: win.height = min(win.height(), win.maximumResizeHeight)
    win.syncComponentValidation()
    b.downPoint.y -= prevH - win.height()
  elif b.resizeN:
    win.height = max(win.height() - dy, minH)
    if win.maximumResizeHeight >= 1: win.height = min(win.height(), win.maximumResizeHeight)
    win.syncComponentValidation()
    win.top = win.top + (prevH - win.height())
    b.downPoint.y += prevH - win.height()

proc onScreenMouseUp(win: Window, e: MouseEvent) =
  let b = win.builderOf()
  b.clearResize()
  enableDrag(win)
  if not win.hasEvent(EventMouseDown, b.downCb): win.registerEvent(EventMouseDown, b.downCb)
  if not win.hasEvent(EventMouseMove, b.moveCb): win.registerEvent(EventMouseMove, b.moveCb)
  if not win.hasEvent(EventMouseOut, b.outCb): win.registerEvent(EventMouseOut, b.outCb)
  screen.instance().unregisterEvent(EventMouseMove, b.screenMoveCb)
  screen.instance().unregisterEvent(EventMouseUp, b.screenUpCb)

proc onWindowMouseMove(win: Window, e: MouseEvent) =
  let b = win.builderOf()
  if win.maximized or drag_manager.instance().isDragging: return
  b.clearResize()
  let x = e.localX()
  let y = e.localY()
  let w = win.width()
  let h = win.height()
  var classToAdd = ""
  var cursor = none(string)
  if win.resizable:
    let tol = b.tolerance
    let rects = buildSrcRects(w, h, newRectangle(tol, tol, w - tol * 2, h - tol * 2))
    if rects[0].containsPoint(x, y): b.resizeN = true; b.resizeW = true; classToAdd = "size-nw"; cursor = some("nwse-resize")
    elif rects[1].containsPoint(x, y): b.resizeN = true; classToAdd = "size-n"; cursor = some("ns-resize")
    elif rects[2].containsPoint(x, y): b.resizeN = true; b.resizeE = true; classToAdd = "size-ne"; cursor = some("nesw-resize")
    elif rects[3].containsPoint(x, y): b.resizeW = true; classToAdd = "size-w"; cursor = some("ew-resize")
    elif rects[5].containsPoint(x, y): b.resizeE = true; classToAdd = "size-e"; cursor = some("ew-resize")
    elif rects[6].containsPoint(x, y): b.resizeS = true; b.resizeW = true; classToAdd = "size-sw"; cursor = some("nesw-resize")
    elif rects[7].containsPoint(x, y): b.resizeS = true; classToAdd = "size-s"; cursor = some("ns-resize")
    elif rects[8].containsPoint(x, y): b.resizeS = true; b.resizeE = true; classToAdd = "size-se"; cursor = some("nwse-resize")
  if classToAdd.len > 0:
    b.wrapper.addClass(classToAdd)
    if win.draggable: win.dragInitiator = nil
  elif not win.draggable and not win.maximized:
    enableDrag(win)
  win.customStyle.cursor = cursor
  if not b.title.isNil: b.title.customStyle.cursor = cursor
  win.invalidateComponentStyle()
  if not b.title.isNil: b.title.invalidateComponentStyle()

proc onTitleDblClick(win: Window) =
  if not win.windowManager.isNil and win.maximizable:
    if win.maximized: win.windowManager.restoreWindow(win)
    else: win.windowManager.maximizeWindow(win)

proc setTitle(win: Window, t: WindowTitle) =
  let b = win.builderOf()
  b.title = t
  win.dragInitiator = t
  t.registerEvent(EventDblClick, proc(e: MouseEvent) = onTitleDblClick(win))

method create*(self: WindowBuilder) =
  let win = Window(self.component)
  win.removeClass("window")
  win.addClass("window-container")
  self.tolerance = 10
  self.downPoint = newPoint()
  self.wrapper = newVBox()
  self.wrapper.addClass("window")
  self.wrapper.addClass("window-wrapper")
  self.wrapper.id = "windowWrapper"
  discard win.addComponent(self.wrapper)
  setTitle(win, newWindowTitle())
  discard self.wrapper.addComponentAt(self.title, 0)
  self.content = newVBox()
  self.content.addClass("window-content")
  self.content.id = "windowContent"
  discard self.wrapper.addComponent(self.content)
  self.downCb = proc(e: MouseEvent) = onWindowMouseDown(win, e)
  self.moveCb = proc(e: MouseEvent) = onWindowMouseMove(win, e)
  self.outCb = proc(e: MouseEvent) =
    self.clearResize()
    enableDrag(win)
  self.screenMoveCb = proc(e: MouseEvent) = onScreenMouseMove(win, e)
  self.screenUpCb = proc(e: MouseEvent) = onScreenMouseUp(win, e)
  win.registerEvent(EventMouseDown, self.downCb)
  win.registerEvent(EventMouseMove, self.moveCb)
  win.registerEvent(EventMouseOut, self.outCb)

method addComponent*(self: WindowBuilder, child: Component): Component =
  let win = Window(self.component)
  if child of WindowTitle:
    if self.title != child:
      if not self.title.isNil:
        discard self.wrapper.removeComponent(self.title)
        win.dragInitiator = nil
      setTitle(win, WindowTitle(child))
      return self.wrapper.addComponentAt(child, 0)
  if child of WindowFooter:
    self.footer = WindowFooter(child)
    return self.wrapper.addComponent(child)
  if child == Component(self.title) or child == Component(self.content) or child == Component(self.footer):
    return self.wrapper.addComponent(child)
  if child != Component(self.wrapper):
    return self.content.addComponent(child)
  nil

method addComponentAt*(self: WindowBuilder, child: Component, index: int): Component =
  if child != Component(self.title) and child != Component(self.content) and child != Component(self.footer):
    return self.content.addComponentAt(child, index)
  nil

# the wrapper/content fill the window once it has an explicit size (Haxe: set_width/set_height overrides)
method validateComponentLayout*(self: Window): bool =
  let b = self.builderOf()
  if not b.wrapper.isNil:
    if (self.compWidth.isSome or self.percentWidth.isSome) and b.wrapper.percentWidth.isNone:
      b.wrapper.percentWidth = some(100.0)
      b.content.percentWidth = some(100.0)
    if (self.compHeight.isSome or self.percentHeight.isSome) and b.wrapper.percentHeight.isNone:
      b.wrapper.percentHeight = some(100.0)
      b.content.percentHeight = some(100.0)
  procCall self.VBox.validateComponentLayout()

proc newWindow*(titleText: string = "Window"): Window =
  result = Window(resizable: false, minimumResizeWidth: -1, minimumResizeHeight: -1,
                  maximumResizeWidth: -1, maximumResizeHeight: -1)
  result.layoutFactory = proc(): Layout = newVerticalLayout()
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder = WindowBuilder(component: c)
  result.initComponent("Window", "VBox", "Box")
  result.addTypeClasses("Window", "VBox", "Box")
  Box(result).registerBoxBehaviours()
  result.customStyle.verticalSpacing = some(0.0)
  for (name, id) in [("minimizable", "windowMinimizeButton"), ("collapsable", "windowCollapseButton"),
                     ("maximizable", "windowMaximizeButton"), ("closable", "windowCloseButton")]:
    proc mk(bid: string): proc(c: ComponentRoot): Behaviour {.closure.} =
      result = proc(c: ComponentRoot): Behaviour =
        let b = WindowButtonBehaviour(buttonId: bid); b.initBehaviour(c); b
    result.behaviours.register(name, mk(id), toVariant(true))
  result.behaviours.register("maximized", proc(c: ComponentRoot): Behaviour =
    let b = WindowMaximizedBehaviour(); b.initBehaviour(c); b)
  result.behaviours.register("minimized", proc(c: ComponentRoot): Behaviour =
    let b = WindowMinimizedBehaviour(); b.initBehaviour(c); b)
  result.behaviours.applyDefaults()
  if titleText.len > 0: result.title = titleText

proc setInstance*(m: WindowManager) = gWindowManager = m
