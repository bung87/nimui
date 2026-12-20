## Popup menu with sub-menus (port of haxe.ui.containers.menus.Menu).
## A child Menu becomes an expandable MenuItem in its parent; the child itself is shown on hover.

import std/[options, tables, strutils]
import ../../core/component
export component
import ../../core/composite_builder
import ../../core/screen
import ../../containers/box
import ../../geom/size as geomSize
import ../../layouts/vertical_layout
import ../../layouts/layout as layoutMod
import ../../util/timer
import ../../util/variant
import ../../call_later
import ../../events/events
import ../../events/menu_event
import ../../events/mouse_event
import ../../events/ui_event
import ../../behaviours/behaviour
import ../../behaviours/default_behaviour
import ./menu_item
export menu_item, menu_event, events

type
  Menu* = ref object of Box
    menuBar*: Component            ## owning MenuBar (set by the bar)
    currentItemVal*: MenuItem
    currentIndexVal*: int
    menuEvents*: MenuEvents

  MenuEvents* = ref object of Events
    menu*: Menu
    currentSubMenu*: Menu
    parentMenu*: Menu
    timer*: Timer
    button*: Component             ## MenuBar button owning this (root) menu
    lastEventSubMenu*: MouseEvent
    hasScreenMouseDown*: bool
    over*: bool
    screenDownCb*: proc(e: MouseEvent) {.closure.}
    onOverCb, onOutCb, itemClickCb, itemOverCb, itemOutCb: proc(e: MouseEvent) {.closure.}
    onHiddenCb, onShownCb: proc(e: UIEvent) {.closure.}

  MenuBuilder* = ref object of CompositeBuilder
    subMenus*: Table[MenuItem, Menu]
    subMenuOrder*: seq[MenuItem]

  MenuLayout* = ref object of VerticalLayout

  MenuPropBehaviour* = ref object of DefaultBehaviour
    name*: string

const TimeMouseOpensMs = 400

proc newMenu*(text: string = ""): Menu

proc builderOf*(self: Menu): MenuBuilder = MenuBuilder(self.compositeBuilder)

proc menuStyleNames*(self: Menu): string = self.behaviours.get("menuStyleNames").toString()
proc `menuStyleNames=`*(self: Menu, v: string) = self.behaviours.set("menuStyleNames", toVariant(v))

proc currentItem*(self: Menu): MenuItem = self.currentItemVal
proc `currentItem=`*(self: Menu, item: MenuItem) =
  self.currentItemVal = item
  var idx = -1
  var i = 0
  for c in self.childComponents:
    if c of MenuItem:
      if c == Component(item): idx = i
      inc i
  self.currentIndexVal = idx
proc currentIndex*(self: Menu): int = self.currentIndexVal

proc eventsOf(m: Menu): MenuEvents = m.menuEvents

# ------------------------------------------------------------------ events
proc findRootMenu*(self: MenuEvents): Menu =
  var refMenu = self.menu
  while not refMenu.isNil:
    let ev = refMenu.menuEvents
    if ev.parentMenu.isNil: return ev.menu
    refMenu = ev.parentMenu
  nil

proc hideCurrentSubMenu*(self: MenuEvents) =
  if self.currentSubMenu.isNil: return
  let sub = self.currentSubMenu
  for child in sub.childComponents: child.removeClass(":hover", true, true)
  sub.menuEvents.hideCurrentSubMenu()
  discard screen.instance().removeComponent(sub, dispose = false)
  self.currentSubMenu = nil

proc removeScreenMouseDown(self: MenuEvents) =
  let root = self.findRootMenu()
  if root.isNil: return
  let rev = root.menuEvents
  rev.hasScreenMouseDown = false
  if not rev.screenDownCb.isNil:
    screen.instance().unregisterEvent(EventMouseDown, rev.screenDownCb)
    screen.instance().unregisterEvent(EventRightMouseDown, rev.screenDownCb)

proc addScreenMouseDown(self: MenuEvents) =
  let root = self.findRootMenu()
  if root.isNil: return
  let rev = root.menuEvents
  if not rev.hasScreenMouseDown:
    rev.hasScreenMouseDown = true
    screen.instance().registerEvent(EventMouseDown, rev.screenDownCb)
    screen.instance().registerEvent(EventRightMouseDown, rev.screenDownCb)

proc hideMenu(self: MenuEvents) =
  let root = self.findRootMenu()
  if root.isNil: return
  let rev = root.menuEvents
  if rev.button.isNil:
    for child in root.childComponents: child.removeClass(":hover", true, true)
    rev.hideCurrentSubMenu()
    discard screen.instance().removeComponent(root, dispose = false)

proc isMouseAimingForSubMenu(self: MenuEvents, e: MouseEvent): bool =
  if self.lastEventSubMenu.isNil or self.currentSubMenu.isNil: return true
  let vX = self.lastEventSubMenu.screenX
  let vY = self.lastEventSubMenu.screenY
  let v2X = self.currentSubMenu.screenLeft()
  let v2Y = self.currentSubMenu.screenTop()
  let v3X = v2X
  let v3Y = self.currentSubMenu.screenTop() + self.currentSubMenu.height()
  proc sign(px, py, p2x, p2y, p3x, p3y: float): float =
    (px - p3x) * (p2y - p3y) - (p2x - p3x) * (py - p3y)
  let d1 = sign(e.screenX, e.screenY, vX, vY, v2X, v2Y)
  let d2 = sign(e.screenX, e.screenY, v2X, v2Y, v3X, v3Y)
  let d3 = sign(e.screenX, e.screenY, v3X, v3Y, vX, vY)
  let hasNeg = d1 < 0 or d2 < 0 or d3 < 0
  let hasPos = d1 > 0 or d2 > 0 or d3 > 0
  not (hasNeg and hasPos)

proc showSubMenu(self: MenuEvents, subMenu: Menu, source: MenuItem) =
  self.hideCurrentSubMenu()
  subMenu.menuStyleNames = self.menu.menuStyleNames
  if self.menu.menuStyleNames.len > 0: subMenu.addClass(self.menu.menuStyleNames)
  var left = source.screenLeft() + source.componentWidth()
  let top = source.screenTop()
  discard screen.instance().addComponent(subMenu)
  subMenu.syncComponentValidation()
  if left + subMenu.componentWidth() > screen.instance().width:
    left = source.screenLeft() - subMenu.componentWidth()
  var offsetX = 0.0
  var offsetY = 0.0
  if not subMenu.style.isNil:
    let pl = subMenu.style.paddingLeft.get(0.0)
    let pt = subMenu.style.paddingTop.get(0.0)
    offsetX = if pl > 1: pl / 2 else: 0.0
    offsetY = if pt > 1: pt - 1 else: 1.0
  subMenu.left = left + offsetX
  subMenu.top = top - offsetY
  self.currentSubMenu = subMenu
  subMenu.menuEvents.addScreenMouseDown()
  subMenu.dispatch(newUIEvent(EventShown))

proc closeAll(self: MenuEvents, item: MenuItem, ev: MouseEvent) =
  let root = self.findRootMenu()
  var before = newUIEvent(EventBeforeClose)
  before.relatedComponentRef = ComponentRoot(item)
  before.relatedEvent = ev
  root.dispatch(before)
  if before.canceled: return
  self.hideMenu()
  self.removeScreenMouseDown()
  self.menu.dispatch(newUIEvent(EventClose))

proc onItemClick(self: MenuEvents, e: MouseEvent) =
  let item = MenuItem(e.target)
  if item.expandable: return
  let me = newMenuEvent(EventMenuSelected)
  me.menu = self.menu
  me.menuItem = item
  let selfRef = self
  discard delay(proc() =
    selfRef.findRootMenu().dispatch(me)
    selfRef.closeAll(item, e), 100)

proc onItemMouseOver(self: MenuEvents, e: MouseEvent) =
  let b = self.menu.builderOf()
  let item = MenuItem(e.target)
  for child in self.menu.childComponents:
    if child != Component(item): child.removeClass(":hover", true, true)
  if not self.parentMenu.isNil:
    var menuItem: MenuItem = nil
    for mi, m in self.parentMenu.builderOf().subMenus:
      if m == self.menu: menuItem = mi
    self.parentMenu.currentItem = menuItem
  if not self.timer.isNil:
    self.timer.stop()
    self.timer = nil
  let selfRef = self
  if b.subMenus.hasKey(item):
    self.menu.currentItem = item
    self.lastEventSubMenu = e
    self.timer = newTimer(TimeMouseOpensMs, proc() =
      selfRef.showSubMenu(b.subMenus[item], item)
      if not selfRef.timer.isNil:
        selfRef.timer.stop()
        selfRef.timer = nil)
  else:
    if not self.currentSubMenu.isNil:
      if not self.isMouseAimingForSubMenu(e):
        self.hideCurrentSubMenu()
        self.lastEventSubMenu = nil
      else:
        self.timer = newTimer(TimeMouseOpensMs, proc() =
          selfRef.hideCurrentSubMenu()
          if not selfRef.timer.isNil:
            selfRef.timer.stop()
            selfRef.timer = nil)
      self.lastEventSubMenu = e

proc onItemMouseOut(self: MenuEvents, e: MouseEvent) =
  if not self.timer.isNil:
    self.timer.stop()
    self.timer = nil
  if not self.currentSubMenu.isNil:
    if not self.menu.currentItem.isNil: self.menu.currentItem.addClass(":hover", true, true)
  else:
    self.menu.currentItem = nil

proc onScreenMouseDown(self: MenuEvents, e: MouseEvent) =
  var close = true
  if self.menu.hitTest(e.screenX, e.screenY): close = false
  elif not self.button.isNil and self.button.hitTest(e.screenX, e.screenY): close = false
  else:
    var refEvents = self.menu.menuEvents
    var refSub = refEvents.currentSubMenu
    while not refSub.isNil:
      if refSub.hitTest(e.screenX, e.screenY):
        close = false
        break
      refEvents = refSub.menuEvents
      refSub = refEvents.currentSubMenu
  if close:
    var before = newUIEvent(EventBeforeClose)
    before.relatedEvent = e
    self.findRootMenu().dispatch(before)
    if before.canceled: return
    self.hideMenu()
    self.removeScreenMouseDown()
    self.menu.dispatch(newUIEvent(EventClose))

method register*(self: MenuEvents) =
  let m = self.menu
  if not m.hasEvent(EventMouseOver, self.onOverCb): m.registerEvent(EventMouseOver, self.onOverCb)
  if not m.hasEvent(EventMouseOut, self.onOutCb): m.registerEvent(EventMouseOut, self.onOutCb)
  if not m.hasEvent(EventHidden, self.onHiddenCb): m.registerEvent(EventHidden, self.onHiddenCb)
  if not m.hasEvent(EventShown, self.onShownCb): m.registerEvent(EventShown, self.onShownCb)
  for child in m.childComponents:
    if child of MenuItem:
      if not child.hasEvent(EventClick, self.itemClickCb): child.registerEvent(EventClick, self.itemClickCb)
      if not child.hasEvent(EventMouseOver, self.itemOverCb): child.registerEvent(EventMouseOver, self.itemOverCb)
      if not child.hasEvent(EventMouseOut, self.itemOutCb): child.registerEvent(EventMouseOut, self.itemOutCb)

method unregister*(self: MenuEvents) =
  let m = self.menu
  m.unregisterEvent(EventMouseOver, self.onOverCb)
  m.unregisterEvent(EventMouseOut, self.onOutCb)
  for child in m.childComponents:
    child.unregisterEvent(EventClick, self.itemClickCb)
    child.unregisterEvent(EventMouseOver, self.itemOverCb)
    child.unregisterEvent(EventMouseOut, self.itemOutCb)
  m.unregisterEvent(EventHidden, self.onHiddenCb)
  m.unregisterEvent(EventShown, self.onShownCb)

proc newMenuEvents(menu: Menu): MenuEvents =
  result = MenuEvents(menu: menu, target: menu)
  let ev = result
  ev.onOverCb = proc(e: MouseEvent) = ev.over = true
  ev.onOutCb = proc(e: MouseEvent) = ev.over = false
  ev.itemClickCb = proc(e: MouseEvent) = ev.onItemClick(e)
  ev.itemOverCb = proc(e: MouseEvent) = ev.onItemMouseOver(e)
  ev.itemOutCb = proc(e: MouseEvent) = ev.onItemMouseOut(e)
  ev.onHiddenCb = proc(e: UIEvent) =
    for child in ev.menu.childComponents: child.removeClass(":hover", true, true)
    ev.hideCurrentSubMenu()
  ev.onShownCb = proc(e: UIEvent) = ev.addScreenMouseDown()
  ev.screenDownCb = proc(e: MouseEvent) = ev.onScreenMouseDown(e)

# ------------------------------------------------------------------ builder
method addComponent*(self: MenuBuilder, child: Component): Component =
  if child of Menu:
    let sub = Menu(child)
    let item = newMenuItem()
    item.id = child.id & "Item"
    item.text = child.text
    let ic = child.behaviours.get("icon")
    if not ic.isNull: item.behaviours.set("icon", ic)
    item.expandable = true
    discard self.component.addComponent(item)
    sub.menuEvents.parentMenu = Menu(self.component)
    sub.registerEvent(EventPropertyChange, proc(e: UIEvent) =
      if e.data.toString() == "text":
        for it, m in self.subMenus:
          if m == sub: it.text = sub.text)
    self.subMenus[item] = sub
    self.subMenuOrder.add item
    return child
  nil

method onComponentAdded*(self: MenuBuilder, child: Component) =
  if child of Menu or child of MenuItem:
    Menu(self.component).menuEvents.register()

method findComponent*(self: MenuBuilder, criteria: string, recursive: bool, searchType: string): Component =
  for it in self.subMenuOrder:
    let menu = self.subMenus[it]
    if searchType == "id" and menu.id == criteria: return menu
    let m = findComponent[Component](menu, criteria, recursive)
    if not m.isNil: return m
  nil

method findComponents*(self: MenuBuilder, styleName: string, maxDepth: int): seq[Component] =
  for it in self.subMenuOrder:
    let menu = self.subMenus[it]
    if styleName.len == 0 or menu.hasClass(styleName): result.add menu
    result.add findComponents[Component](menu, styleName, maxDepth)

method destroy*(self: MenuBuilder) =
  let m = Menu(self.component)
  discard screen.instance().removeComponent(m)
  for it in self.subMenuOrder: discard screen.instance().removeComponent(self.subMenus[it])

method hide*(self: MenuBuilder): bool =
  discard screen.instance().removeComponent(Menu(self.component), dispose = false)
  true

method show*(self: MenuBuilder): bool =
  let m = Menu(self.component)
  discard screen.instance().addComponent(m)
  m.menuEvents.addScreenMouseDown()
  m.dispatch(newUIEvent(EventShown))
  true

# ------------------------------------------------------------------ layout
method resizeChildren*(self: MenuLayout) =
  let c = self.component
  if not c.autoWidth():
    for child in c.childComponents:
      if not child.includeInLayout: continue
      if child.percentWidth.isNone: child.percentWidth = some(100.0)
    procCall self.VerticalLayout.resizeChildren()
  else:
    var biggest = 0.0
    for child in c.childComponents:
      if not child.includeInLayout: continue
      if child.width() <= 0: child.syncComponentValidation()
      if child.width() > biggest: biggest = child.width()
    for child in c.childComponents:
      if not child.includeInLayout: continue
      child.width = biggest

# ------------------------------------------------------------------ property behaviours (text/icon notify the owning bar/menu)
method set*(self: MenuPropBehaviour, value: Variant) =
  procCall self.DefaultBehaviour.set(value)
  let ev = newUIEvent(EventPropertyChange)
  ev.data = toVariant(self.name)
  self.component.dispatch(ev)

proc newMenu*(text: string = ""): Menu =
  result = Menu(currentIndexVal: -1)
  result.layoutFactory = proc(): Layout =
    let l = MenuLayout(); l.calcFullHeights = true; l
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder =
    MenuBuilder(component: c, subMenus: initTable[MenuItem, Menu]())
  result.initComponent("Menu", "Box")
  result.addTypeClasses("Menu", "Box")
  Box(result).registerBoxBehaviours()
  result.behaviours.register("menuStyleNames", proc(c: ComponentRoot): Behaviour = newDefaultBehaviour(c))
  for n in ["text", "icon"]:
    proc mk(name: string): proc(c: ComponentRoot): Behaviour {.closure.} =
      result = proc(c: ComponentRoot): Behaviour =
        let b = MenuPropBehaviour(value: newVariant(), name: name); b.initBehaviour(c); b
    result.behaviours.register(n, mk(n))
  result.menuEvents = newMenuEvents(result)
  result.menuEvents.register()
  if text.len > 0: result.behaviours.set("text", toVariant(text))
