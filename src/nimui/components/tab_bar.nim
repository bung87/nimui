## Tab navigation bar supporting closable tabs, horizontal scrolling buttons, and overflow fillers.

import std/[options, tables, math]
import ../core/component
export component
import ../core/interactive_component
import ../core/composite_builder
import ../containers/box
import ../containers/hbox
import ../components/button
import ../components/label
import ../components/image
import ../geom/size as geomSize
import ../layouts/default_layout
import ../layouts/layout as layoutMod
import ../styles/style
import ../util/variant
import ../events/ui_event
import ../events/mouse_event
import ../events/event_type
import ../behaviours/behaviour
import ../behaviours/data_behaviour
import ../behaviours/default_behaviour
export default_layout
export data_behaviour

type
  TabBarButton* = ref object of Button
    closableVal*: bool

  TabBarButtonLayout* = ref object of ButtonLayout

# --- forward declarations (auto) ---
method repositionChildren*(self: TabBarButtonLayout)
method calcAutoSize*(self: TabBarButtonLayout, exclusions: seq[Component] = @[]): Size
proc closable*(self: TabBarButton): bool {.inline.}
proc `closable=`*(self: TabBarButton, val: bool)
proc newTabBarButtonLayout*(): TabBarButtonLayout =
  TabBarButtonLayout()

method repositionChildren*(self: TabBarButtonLayout) =
  procCall self.ButtonLayout.repositionChildren()
  let img = findComponent[Image](self.component, "tab-close-button")
  if not img.isNil and not img.hidden and self.component.width() > 0:
    img.top = floor((self.component.height() - img.height()) / 2.0)
    img.left = self.component.width() - img.width() - self.paddingRight()

method calcAutoSize*(self: TabBarButtonLayout, exclusions: seq[Component] = @[]): Size =
  result = procCall self.ButtonLayout.calcAutoSize(exclusions)
  let img = findComponent[Image](self.component, "tab-close-button")
  if not img.isNil and not img.hidden:
    result.width += img.width() + self.horizontalSpacing()

proc newTabBarButton*(): TabBarButton =
  result = TabBarButton(closableVal: false, iconPosition: "left", textAlign: "center",
                        repeatInterval: 100)
  result.setupButton(proc(): Layout = newTabBarButtonLayout(), "TabBarButton", "Button", "InteractiveComponent")

proc closable*(self: TabBarButton): bool {.inline.} = self.closableVal
proc `closable=`*(self: TabBarButton, val: bool) =
  if self.closableVal == val: return
  self.closableVal = val
  var img = findComponent[Image](self, "tab-close-button")
  if val and img.isNil:
    img = newImage()
    img.id = "tab-close-button"
    img.addClass("tab-close-button")
    img.includeInLayout = false
    discard self.addComponent(img)
  elif not val and not img.isNil:
    discard self.removeComponent(img)

type
  TabBar* = ref object of Component
    selectedIndexVal*: int
    tabPositionVal*: string
    closableVal*: bool
    buttonWidthVal*, buttonHeightVal*: Option[float]

  TabBarLayout* = ref object of DefaultLayout

  TabBarBuilder* = ref object of CompositeBuilder
    container*: HBox
    filler*: Box
    scrollLeft*: Button
    scrollRight*: Button
    containerPosition*: Option[float]
    childToButton*: Table[Component, Component]

proc newTabBar*(): TabBar
proc selectedIndex*(self: TabBar): int {.inline.}
proc `selectedIndex=`*(self: TabBar, idx: int) {.inline.}
proc removeTab*(self: TabBar, index: int)
proc getTab*(self: TabBar, index: int): Component

proc newTabBarLayout*(): TabBarLayout =
  result = TabBarLayout()
  result.roundFullWidths = true

method repositionChildren*(self: TabBarLayout) =
  procCall self.DefaultLayout.repositionChildren()
  let comp = self.component
  let filler = findComponent[Box](comp, "tabbar-filler", recursive = false)
  let cont = findComponent[Box](comp, "tabbar-contents", recursive = false)
  if not filler.isNil and not cont.isNil:
    filler.width = comp.width() - cont.width()
    filler.height = comp.height()
    filler.left = cont.width()
  let leftFiller = findComponent[Component](comp, "tabbar-filler-left", recursive = false)
  if not leftFiller.isNil: leftFiller.height = comp.height()
  let rightFiller = findComponent[Component](comp, "tabbar-filler-right", recursive = false)
  if not rightFiller.isNil:
    rightFiller.left = comp.width() - rightFiller.width()
    rightFiller.height = comp.height()

  if not cont.isNil:
    var maxH = 0.0
    for button in cont.childComponents:
      button.validateNow()
      if button.componentHeight() > maxH: maxH = button.componentHeight()
    if maxH > 0:
      for button in cont.childComponents: button.componentHeight = maxH

  let left = findComponent[Button](comp, "tabbar-scroll-left", recursive = false)
  let right = findComponent[Button](comp, "tabbar-scroll-right", recursive = false)
  if not left.isNil and not left.hidden:
    var x = comp.width() - left.width()
    if not right.isNil: x -= right.width()
    if left.style.isNil: left.validateNow()
    left.left = x - left.marginLeft()
    left.top = (comp.height() / 2) - (left.height() / 2)
  if not right.isNil and not right.hidden:
    right.left = comp.width() - right.width() - right.marginLeft()
    right.top = (comp.height() / 2) - (right.height() / 2)

method calcAutoSize*(self: TabBarLayout, exclusions: seq[Component] = @[]): Size =
  result = procCall self.DefaultLayout.calcAutoSize(exclusions)
  var maxH = 0.0
  for b in findComponents[TabBarButton](self.component):
    if b.height() > maxH: maxH = b.height()
  result.height = maxH + self.paddingTop() + self.paddingBottom()

proc isInternal(self: TabBarBuilder, child: Component): bool =
  child == Component(self.container) or child == Component(self.scrollLeft) or
  child == Component(self.scrollRight) or child == Component(self.filler) or
  child.id == "tabbar-filler-left" or child.id == "tabbar-filler-right"

proc createContainer(self: TabBarBuilder) =
  if self.filler.isNil:
    self.filler = newBox()
    self.filler.id = "tabbar-filler"
    self.filler.addClass("tabbar-filler")
    self.filler.includeInLayout = false
    discard self.component.addComponent(self.filler)
  if self.container.isNil:
    self.container = newHBox()
    self.container.id = "tabbar-contents"
    self.container.addClass("tabbar-contents")
    discard self.component.addComponent(self.container)

proc newTabBarBuilder*(tb: TabBar): TabBarBuilder =
  result = TabBarBuilder(component: tb, containerPosition: none(float), childToButton: initTable[Component, Component]())

method create*(self: TabBarBuilder) =
  self.createContainer()

proc checkLeftRightFillers(self: TabBarBuilder) =
  let tb = self.component
  var leftFiller = findComponent[Component](tb, "tabbar-filler-left", recursive = false)
  let pos = self.containerPosition.get(0.0)
  if self.containerPosition.isSome and pos < 0:
    if leftFiller.isNil:
      leftFiller = newBox()
      leftFiller.id = "tabbar-filler-left"
      leftFiller.addClass("tabbar-filler-left")
      leftFiller.includeInLayout = false
      discard tb.addComponent(leftFiller)
    leftFiller.show()
  elif not leftFiller.isNil:
    leftFiller.hide()

  var rightFiller = findComponent[Component](tb, "tabbar-filler-right", recursive = false)
  let maxPos = -(self.container.width() - tb.width())
  if self.containerPosition.isSome and pos > maxPos:
    if rightFiller.isNil:
      rightFiller = newBox()
      rightFiller.id = "tabbar-filler-right"
      rightFiller.addClass("tabbar-filler-right")
      rightFiller.includeInLayout = false
      discard tb.addComponent(rightFiller)
    rightFiller.show()
  elif not rightFiller.isNil:
    rightFiller.hide()

const scrollIncrement = 20.0

proc scrollLeftBy(self: TabBarBuilder) =
  if self.scrollLeft.isNil or self.scrollLeft.hidden: return
  let tb = TabBar(self.component)
  var x = self.container.left + scrollIncrement
  if x > tb.layout.paddingLeft(): x = tb.layout.paddingLeft()
  self.containerPosition = some(x)
  self.container.left = x
  self.checkLeftRightFillers()

proc scrollRightBy(self: TabBarBuilder) =
  if self.scrollRight.isNil or self.scrollRight.hidden: return
  let tb = TabBar(self.component)
  var x = self.container.left - scrollIncrement
  var maxX = -(self.container.width() - tb.width())
  if not self.scrollLeft.isNil and not self.scrollLeft.hidden:
    maxX -= self.scrollLeft.width()
    maxX -= tb.layout.horizontalSpacing()
  if not self.scrollRight.isNil and not self.scrollRight.hidden:
    maxX -= self.scrollRight.width()
  if x < maxX: x = maxX
  self.containerPosition = some(x)
  self.container.left = x
  self.checkLeftRightFillers()

proc showScrollButtons(self: TabBarBuilder) =
  let tb = self.component
  let selfRef = self
  if self.scrollLeft.isNil:
    self.scrollLeft = newButton()
    self.scrollLeft.id = "tabbar-scroll-left"
    self.scrollLeft.addClass("tabbar-scroll-left")
    self.scrollLeft.includeInLayout = false
    self.scrollLeft.repeater = true
    discard tb.addComponent(self.scrollLeft)
    self.scrollLeft.onClick = proc(e: MouseEvent) = selfRef.scrollLeftBy()
  else:
    self.scrollLeft.show()
  if self.scrollRight.isNil:
    self.scrollRight = newButton()
    self.scrollRight.id = "tabbar-scroll-right"
    self.scrollRight.addClass("tabbar-scroll-right")
    self.scrollRight.includeInLayout = false
    self.scrollRight.repeater = true
    discard tb.addComponent(self.scrollRight)
    self.scrollRight.onClick = proc(e: MouseEvent) = selfRef.scrollRightBy()
  else:
    self.scrollRight.show()

proc hideScrollButtons(self: TabBarBuilder) =
  if not self.scrollLeft.isNil: self.scrollLeft.hide()
  if not self.scrollRight.isNil: self.scrollRight.hide()

method validateComponentLayout*(self: TabBarBuilder): bool =
  if self.container.isNil: return false
  let tb = TabBar(self.component)
  if self.containerPosition.isNone: self.containerPosition = some(tb.layout.paddingLeft())
  if self.container.width() > tb.layout.usableWidth() and tb.layout.usableWidth() > 0:
    self.showScrollButtons()
    self.container.left = self.containerPosition.get(0.0)
  else:
    self.hideScrollButtons()
    self.containerPosition = none(float)
  self.checkLeftRightFillers()
  true

proc onTabMouseDown(tb: TabBar, e: MouseEvent) =
  let builder = TabBarBuilder(tb.compositeBuilder)
  let button = e.target
  let close = findComponent[Image](button, "tab-close-button", recursive = false)
  var select = true
  if not close.isNil:
    select = not close.hitTest(e.screenX, e.screenY)
  if select:
    tb.selectedIndex = builder.container.getComponentIndex(button)

proc createTabBarButton(self: TabBarBuilder, child: Component): TabBarButton =
  let tb = TabBar(self.component)
  let button = newTabBarButton()
  button.addClass("tabbar-button")
  if tb.tabPositionVal == "bottom": button.addClass(":bottom")
  if child.disabled: button.disabled = true
  button.id = child.id
  button.behaviours.set("text", toVariant(child.text))
  let tip = child.behaviours.get("tooltip")
  if not tip.isNull: button.behaviours.set("tooltip", tip)
  button.userData = child.userData
  if child of Button:
    let ic = child.behaviours.get("icon")
    if not ic.isNull: button.behaviours.set("icon", ic)
  button.closable = tb.closableVal
  if tb.buttonWidthVal.isSome: button.componentWidth = tb.buttonWidthVal.get()
  if tb.buttonHeightVal.isSome: button.componentHeight = tb.buttonHeightVal.get()
  if child.styleNames.len > 0: button.styleNames = child.styleNames
  self.childToButton[child] = button
  button

proc wireTab(self: TabBarBuilder, button: Component) =
  let tb = TabBar(self.component)
  button.registerEvent(EventMouseDown, proc(e: MouseEvent) = onTabMouseDown(tb, e))

proc addTab(self: TabBarBuilder, child: Component): Component =
  let tb = TabBar(self.component)
  let button = self.createTabBarButton(child)
  result = self.container.addComponent(button)
  self.wireTab(button)
  if tb.selectedIndexVal < 0 and tb.behaviours.get("selectedIndex").toInt() < 0:
    tb.selectedIndex = 0

method addComponent*(self: TabBarBuilder, child: Component): Component =
  if not self.isInternal(child): return self.addTab(child)
  nil

method addComponentAt*(self: TabBarBuilder, child: Component, index: int): Component =
  if self.isInternal(child): return nil
  let tb = TabBar(self.component)
  let button = self.createTabBarButton(child)
  result = self.container.addComponentAt(button, index)
  self.wireTab(button)
  if tb.selectedIndexVal < 0: tb.selectedIndex = 0
  elif index <= tb.selectedIndexVal: tb.selectedIndex = tb.selectedIndexVal + 1

method numComponents*(self: TabBarBuilder): Option[int] =
  if self.container.isNil: none(int) else: some(self.container.childComponents.len)

method removeComponent*(self: TabBarBuilder, child: Component, dispose: bool = true, invalidate: bool = true): Component =
  if self.isInternal(child): return nil
  let idx = self.container.getComponentIndex(child)
  if idx != -1:
    TabBar(self.component).removeTab(idx)
    return child
  nil

method removeComponentAt*(self: TabBarBuilder, index: int, dispose: bool = true, invalidate: bool = true): Component =
  let child = self.getComponentAt(index)
  if not child.isNil: TabBar(self.component).removeTab(index)
  child

method getComponentIndex*(self: TabBarBuilder, child: Component): int =
  if self.isInternal(child): return -1
  self.container.getComponentIndex(child)

method getComponentAt*(self: TabBarBuilder, index: int): Component =
  if self.container.isNil or index < 0 or index >= self.container.childComponents.len: return nil
  self.container.childComponents[index]

type
  TabBarSelectedIndexBehaviour* = ref object of DataBehaviour
  TabBarTabPositionBehaviour* = ref object of DataBehaviour
  TabBarClosableBehaviour* = ref object of DataBehaviour

proc refreshTabVisuals(tab: Component) =
  tab.invalidateComponentStyle(false, true)
  let lbl = findComponent[Label](tab, "")
  if not lbl.isNil: lbl.invalidateComponent()
  let ic = findComponent[Image](tab, "")
  if not ic.isNil: ic.invalidateComponent()

method validateData*(self: TabBarSelectedIndexBehaviour) =
  let tb = TabBar(self.component)
  let builder = TabBarBuilder(tb.compositeBuilder)
  if builder.container.isNil: return
  var idx = self.value.toInt()
  if idx < 0: return
  if idx > builder.container.childComponents.len - 1:
    self.value = toVariant(builder.container.childComponents.len - 1)
    return
  let before = newUIEvent(EventBeforeChange)
  tb.dispatch(before)
  if before.canceled:
    self.value = self.previousValue
    return
  let tab = builder.container.childComponents[idx]
  if tab.isNil: return
  let old = findComponent[Component](builder.container, "tabbar-button-selected", recursive = false)
  if not old.isNil:
    old.removeClass("tabbar-button-selected")
    refreshTabVisuals(old)
  tab.addClass("tabbar-button-selected")
  refreshTabVisuals(tab)
  tb.selectedIndexVal = idx

  # scroll the selected tab into view
  let rangeMin = abs(builder.container.left)
  var rangeMax = rangeMin + tb.width()
  let left = findComponent[Button](tb, "tabbar-scroll-left", recursive = false)
  let right = findComponent[Button](tb, "tabbar-scroll-right", recursive = false)
  if not left.isNil and not left.hidden:
    rangeMax -= left.width()
    rangeMax -= tb.layout.horizontalSpacing()
  if not right.isNil and not right.hidden: rangeMax -= right.width()
  if tab.left < rangeMin or (tab.left + tab.width()) > rangeMax:
    var maxX = -(builder.container.width() - tb.width())
    var x = -tab.left + tb.layout.paddingLeft()
    if not left.isNil and not left.hidden:
      maxX -= left.width()
      maxX -= tb.layout.horizontalSpacing()
    if not right.isNil and not right.hidden: maxX -= right.width()
    if x < maxX: x = maxX
    builder.containerPosition = some(x)
    builder.container.left = x
    builder.checkLeftRightFillers()
  tb.invalidateComponentLayout()
  tb.dispatch(newUIEvent(EventChange))

method validateData*(self: TabBarTabPositionBehaviour) =
  let tb = TabBar(self.component)
  let builder = TabBarBuilder(tb.compositeBuilder)
  if builder.container.isNil: return
  let bottom = self.value.toString() == "bottom"
  tb.tabPositionVal = self.value.toString()
  if bottom:
    tb.addClass(":bottom")
    for child in builder.container.childComponents: child.addClass(":bottom")
  else:
    tb.removeClass(":bottom")
    for child in builder.container.childComponents: child.removeClass(":bottom")

method validateData*(self: TabBarClosableBehaviour) =
  let tb = TabBar(self.component)
  let builder = TabBarBuilder(tb.compositeBuilder)
  tb.closableVal = self.value.toBool()
  if builder.container.isNil: return
  for b in builder.container.childComponents:
    if b of TabBarButton: TabBarButton(b).closable = tb.closableVal

proc removeTab*(self: TabBar, index: int) =
  let builder = TabBarBuilder(self.compositeBuilder)
  if builder.container.isNil or index < 0 or index >= builder.container.childComponents.len: return
  let selected = self.selectedIndexVal
  var newSelected = selected
  if index < selected: dec newSelected
  elif index == selected:
    self.selectedIndexVal = -1
    newSelected = selected
    if newSelected > builder.container.childComponents.len - 2:
      newSelected = builder.container.childComponents.len - 2
  let removed = builder.container.removeComponentAt(index)
  for k, v in builder.childToButton:
    if v == removed:
      builder.childToButton.del(k)
      break
  var ev = newUIEvent(EventClose)
  ev.data = toVariant(index)
  ev.target = removed
  self.dispatch(ev)
  self.behaviours.set("selectedIndex", toVariant(newSelected))

proc getTab*(self: TabBar, index: int): Component =
  let builder = TabBarBuilder(self.compositeBuilder)
  builder.getComponentAt(index)

proc tabCount*(self: TabBar): int =
  let builder = TabBarBuilder(self.compositeBuilder)
  if builder.container.isNil: 0 else: builder.container.childComponents.len

proc registerTabBarBehaviours*(self: TabBar) =
  self.behaviours.register("selectedIndex", proc(c: ComponentRoot): Behaviour =
    let b = TabBarSelectedIndexBehaviour(); b.initBehaviour(c); b
  , toVariant(-1))
  self.behaviours.register("tabPosition", proc(c: ComponentRoot): Behaviour =
    let b = TabBarTabPositionBehaviour(); b.initBehaviour(c); b
  , toVariant("top"))
  self.behaviours.register("closable", proc(c: ComponentRoot): Behaviour =
    let b = TabBarClosableBehaviour(); b.initBehaviour(c); b
  , toVariant(false))
  self.behaviours.applyDefaults()

proc newTabBar*(): TabBar =
  result = TabBar(
    selectedIndexVal: -1,
    tabPositionVal: "top",
    closableVal: false,
    buttonWidthVal: none(float),
    buttonHeightVal: none(float)
  )
  result.layoutFactory = proc(): Layout = newTabBarLayout()
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder = newTabBarBuilder(TabBar(c))
  result.initComponent("TabBar")
  result.addTypeClasses("TabBar")
  result.registerTabBarBehaviours()

proc selectedIndex*(self: TabBar): int {.inline.} = self.selectedIndexVal
proc `selectedIndex=`*(self: TabBar, idx: int) {.inline.} =
  self.behaviours.set("selectedIndex", toVariant(idx))

proc closable*(self: TabBar): bool {.inline.} = self.closableVal
proc `closable=`*(self: TabBar, val: bool) =
  self.behaviours.set("closable", toVariant(val))

proc tabPosition*(self: TabBar): string {.inline.} = self.tabPositionVal
proc `tabPosition=`*(self: TabBar, val: string) =
  self.behaviours.set("tabPosition", toVariant(val))

proc selectedTab*(self: TabBar): Component =
  let builder = TabBarBuilder(self.compositeBuilder)
  if builder.container.isNil: return nil
  findComponent[Component](builder.container, "tabbar-button-selected", recursive = false)
