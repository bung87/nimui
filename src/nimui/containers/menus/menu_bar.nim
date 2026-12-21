## Horizontal bar of top-level menus (port of haxe.ui.containers.menus.MenuBar).
## Each child Menu becomes a Button; the Menu itself is shown below the button when it is toggled.

import std/[options, strutils]
import ../../core/component
export component
import ../../core/composite_builder
import ../../core/screen
import ../../containers/hbox
import ../../components/button
import ../../layouts/horizontal_layout
import ../../layouts/layout as layoutMod
import ../../util/variant
import ../../events/events
import ../../events/ui_event
import ../../events/mouse_event
import ../../events/menu_event
import ../../behaviours/behaviour
import ../../behaviours/default_behaviour
import ./menu
import ./menu_item
export menu, menu_item, hbox

type
  MenuBar* = ref object of HBox
    barEvents*: MenuBarEvents

  MenuBarEvents* = ref object of Events
    bar*: MenuBar
    currentMenu*: Menu
    currentButton*: Button
    buttonClickCb, buttonOverCb, completeButtonCb: proc(e: MouseEvent) {.closure.}
    menuCloseCb: proc(e: UIEvent) {.closure.}
    menuSelectedCb: proc(e: MenuEvent) {.closure.}

  MenuBarBuilder* = ref object of CompositeBuilder
    buttons*: seq[Button]
    menus*: seq[Menu]

proc newMenuBar*(): MenuBar

proc builderOf*(bar: MenuBar): MenuBarBuilder = MenuBarBuilder(bar.compositeBuilder)

proc menuStyleNames*(self: MenuBar): string = self.behaviours.get("menuStyleNames").toString()
proc `menuStyleNames=`*(self: MenuBar, v: string) = self.behaviours.set("menuStyleNames", toVariant(v))

proc mouseXY(): (float, float) =
  let s = screen.instance()
  (s.currentMouseX.get(-1.0), s.currentMouseY.get(-1.0))

proc hideCurrentMenu(self: MenuBarEvents, force: bool = false)

proc showMenu(self: MenuBarEvents, index: int, force: bool = false) =
  let b = self.bar.builderOf()
  let menu = b.menus[index]
  menu.addClass("primary-menu")
  let hasChildren = menu.childComponents.len > 0
  let target = b.buttons[index]
  if self.currentMenu == menu: return
  menu.menuBar = self.bar
  for button in b.buttons:
    if button != target:
      button.selected = false
      # toggle buttons skip :hover removal in their MouseOut handler while selected,
      # so deselecting alone leaves a stale :hover behind
      button.removeClass(":hover", true, button.recursiveStyling)
  target.selected = true
  self.hideCurrentMenu(force)
  menu.menuEvents.button = target
  if not menu.hasEvent(EventClose, self.menuCloseCb): menu.registerEvent(EventClose, self.menuCloseCb)
  var rtl = false
  if hasChildren:
    var left = target.screenLeft()
    var marginTop = 0.0
    if not menu.style.isNil: marginTop = menu.style.marginTop.get(0.0)
    let top = target.screenTop() + target.componentHeight() - 1.0 + marginTop
    menu.menuStyleNames = self.bar.menuStyleNames
    if self.bar.menuStyleNames.len > 0: menu.addClass(self.bar.menuStyleNames)
    menu.addClass("expanded")
    if findComponent[Component](menu, "menu-filler", false).isNil:
      let filler = newComponent()
      filler.horizontalAlign = "right"
      filler.includeInLayout = false
      filler.addClass("menu-filler")
      filler.id = "menu-filler"
      discard menu.addComponent(filler)
    menu.show()
    menu.syncComponentValidation()
    if left + menu.componentWidth() > screen.instance().width:
      left = target.screenLeft() - menu.componentWidth() + target.componentWidth()
      rtl = true
    menu.left = left
    menu.top = top - 1.0
  self.currentButton = target
  self.currentMenu = menu
  if hasChildren:
    var cx = menu.width() - self.currentButton.width()
    var offset = 0.0
    if not self.currentMenu.style.isNil and self.currentMenu.style.borderRadiusTopRight.get(0.0) > 0:
      offset = self.currentMenu.style.borderRadiusTopRight.get() - 1
    cx -= offset
    let filler = findComponent[Component](menu, "menu-filler", false)
    if cx > 0 and not filler.isNil:
      cx += 1
      filler.width = cx
      if not rtl: filler.left = menu.width() - cx - offset
    elif not filler.isNil:
      discard menu.removeComponent(filler)
    if not self.currentMenu.hasEvent(EventMenuSelected, self.menuSelectedCb):
      self.currentMenu.registerEvent(EventMenuSelected, self.menuSelectedCb)
    let me = newMenuEvent(EventMenuOpened)
    me.menu = self.currentMenu
    self.currentMenu.dispatch(me)
    self.bar.dispatch(me)

proc hideCurrentMenu(self: MenuBarEvents, force: bool = false) =
  if self.currentMenu.isNil: return
  let b = self.bar.builderOf()
  for button in b.buttons:
    if button.hasClass("menubar-button-no-children-active"):
      button.swapClass("menubar-button-no-children", "menubar-button-no-children-active")
  let (mx, my) = mouseXY()
  if not force and self.currentMenu.hitTest(mx, my):
    var before = newUIEvent(EventBeforeClose)
    for c in self.currentMenu.findComponentsUnderPoint(mx, my):
      if c of MenuItem:
        before.relatedComponentRef = ComponentRoot(c)
        break
    self.currentMenu.dispatch(before)
    if before.canceled: return
    var before2 = newUIEvent(EventBeforeClose)
    before2.relatedComponentRef = before.relatedComponentRef
    self.bar.dispatch(before2)
    if before2.canceled: return
  let me = newMenuEvent(EventMenuClosed)
  me.menu = self.currentMenu
  self.currentMenu.dispatch(me)
  self.bar.dispatch(me)
  self.currentMenu.unregisterEvent(EventMenuSelected, self.menuSelectedCb)
  self.currentMenu.hide()
  self.currentButton.selected = false
  # keep :hover only while the pointer is actually over the button (see showMenu)
  if not self.currentButton.hitTest(mx, my):
    self.currentButton.removeClass(":hover", true, self.currentButton.recursiveStyling)
  self.currentButton = nil
  self.currentMenu = nil

proc indexOfButton(b: MenuBarBuilder, btn: Component): int =
  for i, x in b.buttons:
    if x == btn: return i
  -1

method register*(self: MenuBarEvents) =
  let b = self.bar.builderOf()
  for button in b.buttons:
    if not button.hasEvent(EventClick, self.buttonClickCb): button.registerEvent(EventClick, self.buttonClickCb)
    if not button.hasEvent(EventMouseOver, self.buttonOverCb): button.registerEvent(EventMouseOver, self.buttonOverCb)

method unregister*(self: MenuBarEvents) =
  let b = self.bar.builderOf()
  for button in b.buttons:
    button.unregisterEvent(EventClick, self.buttonClickCb)
    button.unregisterEvent(EventMouseOver, self.buttonOverCb)

proc newMenuBarEvents(bar: MenuBar): MenuBarEvents =
  result = MenuBarEvents(bar: bar, target: bar)
  let ev = result
  ev.completeButtonCb = proc(e: MouseEvent) =
    e.target.unregisterEvent(EventMouseOut, ev.completeButtonCb)
    ev.hideCurrentMenu()
  ev.buttonClickCb = proc(e: MouseEvent) =
    let b = ev.bar.builderOf()
    let target = Button(e.target)
    let index = b.indexOfButton(target)
    if index < 0: return
    if not target.toggle:
      let menu = b.menus[index]
      let me = newMenuEvent(EventMenuSelected)
      me.menu = menu
      ev.bar.dispatch(me)
      target.registerEvent(EventMouseOut, ev.completeButtonCb)
      menu.dispatch(newMouseEvent(EventClick))
      return
    if target.selected: ev.showMenu(index)
    elif not ev.currentButton.isNil: ev.hideCurrentMenu()
  ev.buttonOverCb = proc(e: MouseEvent) =
    if ev.currentMenu.isNil: return
    let b = ev.bar.builderOf()
    let index = b.indexOfButton(e.target)
    if index < 0: return
    if b.menus[index] != ev.currentMenu: ev.showMenu(index, true)
  ev.menuCloseCb = proc(e: UIEvent) =
    if ev.currentMenu == Menu(e.target): ev.hideCurrentMenu()
  ev.menuSelectedCb = proc(e: MenuEvent) =
    let ne = newMenuEvent(EventMenuSelected)
    ne.menu = e.menu
    ne.menuItem = e.menuItem
    ev.bar.dispatch(ne)
    ev.hideCurrentMenu()

# ------------------------------------------------------------------ builder
proc styleMenuButton(self: MenuBarBuilder, menu: Menu, button: Button) =
  let hasChildren = menu.childComponents.len > 0
  if hasChildren: button.swapClass("menubar-button", "menubar-button-no-children")
  else: button.swapClass("menubar-button-no-children", "menubar-button")
  button.toggle = hasChildren
  MenuBar(self.component).barEvents.register()

method addComponent*(self: MenuBarBuilder, child: Component): Component =
  if child of Menu:
    let menu = Menu(child)
    let bar = MenuBar(self.component)
    let button = newButton()
    button.text = menu.text
    let ic = menu.behaviours.get("icon")
    if not ic.isNull: button.behaviours.set("icon", ic)
    button.hidden = child.hidden
    button.allowFocus = false
    button.disabled = child.disabled
    self.buttons.add button
    discard bar.addComponent(button)
    self.menus.add menu
    self.styleMenuButton(menu, button)
    let selfRef = self
    menu.registerEvent(EventComponentAdded, proc(e: UIEvent) =
      let i = selfRef.menus.find(Menu(e.target))
      if i >= 0: selfRef.styleMenuButton(selfRef.menus[i], selfRef.buttons[i]))
    menu.registerEvent(EventComponentRemoved, proc(e: UIEvent) =
      let i = selfRef.menus.find(Menu(e.target))
      if i >= 0: selfRef.styleMenuButton(selfRef.menus[i], selfRef.buttons[i]))
    menu.registerEvent(EventPropertyChange, proc(e: UIEvent) =
      let m = Menu(e.target)
      let i = selfRef.menus.find(m)
      if i < 0: return
      case e.data.toString()
      of "text": selfRef.buttons[i].text = m.text
      of "icon": selfRef.buttons[i].behaviours.set("icon", m.behaviours.get("icon"))
      else: discard)
    return menu
  nil

method addComponentAt*(self: MenuBarBuilder, child: Component, index: int): Component = nil
method removeComponent*(self: MenuBarBuilder, child: Component, dispose: bool = true, invalidate: bool = true): Component = nil

method findComponent*(self: MenuBarBuilder, criteria: string, recursive: bool, searchType: string): Component =
  for menu in self.menus:
    if searchType == "id" and menu.id == criteria: return menu
    let m = findComponent[Component](menu, criteria, recursive)
    if not m.isNil: return m
  nil

method findComponents*(self: MenuBarBuilder, styleName: string, maxDepth: int): seq[Component] =
  for menu in self.menus:
    if styleName.len == 0 or menu.hasClass(styleName): result.add menu
    result.add findComponents[Component](menu, styleName, maxDepth)

method destroy*(self: MenuBarBuilder) =
  for m in self.menus: discard screen.instance().removeComponent(m)
  self.menus = @[]

proc newMenuBar*(): MenuBar =
  result = MenuBar()
  result.layoutFactory = proc(): Layout = newHorizontalLayout()
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder = MenuBarBuilder(component: c)
  result.initComponent("MenuBar", "HBox", "Box")
  result.addTypeClasses("MenuBar", "HBox", "Box")
  Box(result).registerBoxBehaviours()
  result.behaviours.register("menuStyleNames", proc(c: ComponentRoot): Behaviour = newDefaultBehaviour(c))
  result.barEvents = newMenuBarEvents(result)
