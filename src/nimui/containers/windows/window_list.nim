## Taskbar listing open windows (port of haxe.ui.containers.windows.WindowList).

import std/[tables, options]
import ../../core/component
export component
import ../../containers/hbox
import ../../layouts/horizontal_layout
import ../../layouts/layout as layoutMod
import ../../components/button
import ../../components/image
import ../../geom/size as geomSize
import ../../events/mouse_event
import ../../events/ui_event
import ../../util/variant
import ./window
export window, button

type
  WindowList* = ref object of HBox
    windowManager*: WindowManager
    itemMap: Table[Window, WindowListItem]
    openWindows*: HBox
    addedCb, closedCb, activatedCb: proc(e: WindowEvent) {.closure.}
    titleCb: proc(e: WindowEvent) {.closure.}

  WindowListItem* = ref object of Button
    relatedWindow*: Window

  WindowListItemLayout* = ref object of ButtonLayout

proc findWindowList(c: Component): WindowList =
  var p = c.parentComponent
  while not p.isNil:
    if p of WindowList: return WindowList(p)
    p = p.parentComponent
  nil

method repositionChildren*(self: WindowListItemLayout) =
  procCall self.ButtonLayout.repositionChildren()
  let image = findComponent[Image](self.component, "window-list-close-button", false)
  if not image.isNil and not image.hidden and self.component.componentWidth() > 0:
    image.top = float(int((self.component.componentHeight() / 2) - (image.componentHeight() / 2))) +
                self.marginTop(image) - self.marginBottom(image)
    image.left = self.component.componentWidth() - image.componentWidth() - self.paddingRight() +
                 self.marginLeft(image) - self.marginRight(image)

method calcAutoSize*(self: WindowListItemLayout, exclusions: seq[Component] = @[]): Size =
  result = procCall self.ButtonLayout.calcAutoSize(exclusions)
  let image = findComponent[Image](self.component, "window-list-close-button", false)
  if not image.isNil and not image.hidden:
    result.width += image.width() + self.horizontalSpacing()

proc newWindowListItem*(): WindowListItem =
  result = WindowListItem()
  result.setupButton(proc(): Layout = WindowListItemLayout(), "WindowListItem", "Button", "InteractiveComponent")
  let item = result
  item.toggle = true
  item.selected = true
  item.customStyle.iconPosition = some("far-left")
  let image = newImage()
  image.id = "window-list-close-button"
  image.addClass("window-list-close-button")
  image.includeInLayout = false
  image.registerEvent(EventClick, proc(e: MouseEvent) =
    e.canceled = true
    let wl = findWindowList(item)
    if not wl.isNil and not item.relatedWindow.isNil: discard wl.windowManager.closeWindow(item.relatedWindow))
  image.registerEvent(EventMouseDown, proc(e: MouseEvent) = e.canceled = true)
  discard item.addComponent(image)
  item.registerEvent(EventClick, proc(e: MouseEvent) =
    # componentGroup semantics: a click always leaves this item selected and activates its window
    item.selected = true
    let wl = findWindowList(item)
    if wl.isNil or item.relatedWindow.isNil: return
    if item.relatedWindow.minimized: wl.windowManager.restoreWindow(item.relatedWindow)
    wl.windowManager.bringToFront(item.relatedWindow))

method onReady*(self: WindowList) =
  procCall self.HBox.onReady()
  if self.windowManager.isNil: self.windowManager = window.instance()
  self.windowManager.registerEvent(EventWindowAdded, self.addedCb)
  self.windowManager.registerEvent(EventWindowClosed, self.closedCb)
  self.windowManager.registerEvent(EventWindowActivated, self.activatedCb)

proc newWindowList*(): WindowList =
  result = WindowList(itemMap: initTable[Window, WindowListItem]())
  result.layoutFactory = proc(): Layout = newHorizontalLayout()
  result.initComponent("WindowList", "HBox", "Box")
  result.addTypeClasses("WindowList", "HBox", "Box")
  Box(result).registerBoxBehaviours()
  result.percentWidth = some(100.0)
  result.openWindows = newHBox()
  result.openWindows.id = "openWindows"
  result.openWindows.percentWidth = some(100.0)
  result.openWindows.percentHeight = some(100.0)
  result.openWindows.customStyle.horizontalSpacing = some(0.0)
  discard result.addComponent(result.openWindows)
  let wl = result
  wl.titleCb = proc(e: WindowEvent) =
    let w = e.window()
    if wl.itemMap.hasKey(w): wl.itemMap[w].text = w.title
  wl.addedCb = proc(e: WindowEvent) =
    let w = e.window()
    let item = newWindowListItem()
    w.registerEvent(EventWindowTitleChanged, wl.titleCb)
    item.text = w.title
    let ic = w.icon
    if not ic.isNull: item.behaviours.set("icon", ic)
    item.relatedWindow = w
    discard wl.openWindows.addComponent(item)
    wl.itemMap[w] = item
  wl.closedCb = proc(e: WindowEvent) =
    let w = e.window()
    w.unregisterEvent(EventWindowTitleChanged, wl.titleCb)
    if wl.itemMap.hasKey(w):
      discard wl.openWindows.removeComponent(wl.itemMap[w])
      wl.itemMap.del(w)
  wl.activatedCb = proc(e: WindowEvent) =
    let w = e.window()
    if wl.itemMap.hasKey(w):
      for other in wl.itemMap.values:
        if other != wl.itemMap[w]: other.selected = false   # Haxe: componentGroup "windowlist"
      wl.itemMap[w].selected = true
