## Tabbed view container synchronizing a TabBar header with stacked page content
## (port of haxe.ui.containers.TabView).

import std/[options, tables]
import ../core/component
export component
import ../core/composite_builder
import ../containers/box
import ../components/tab_bar
import ../components/button
import ../geom/size as geomSize
import ../layouts/default_layout
import ../layouts/layout as layoutMod
import ../layouts/layout_factory
import ../behaviours/behaviour
import ../behaviours/data_behaviour
import ../behaviours/default_behaviour
import ../util/variant
import ../events/ui_event
export default_layout
export data_behaviour

type
  TabView* = ref object of Component
    pageIndexVal*: int
    tabPositionVal*: string
    closableVal*: bool

  TabViewLayout* = ref object of DefaultLayout
  TabViewBuilder* = ref object of CompositeBuilder
    tabs*: TabBar
    content*: Box
    currentView*: Component
    views*: seq[Component]
    wired*: bool

proc newTabView*(): TabView
proc pageIndex*(self: TabView): int {.inline.}
proc `pageIndex=`*(self: TabView, idx: int) {.inline.}

proc newTabViewLayout*(): TabViewLayout = TabViewLayout()

method repositionChildren*(self: TabViewLayout) =
  let comp = self.component
  let tabs = findComponent[TabBar](comp, "", recursive = false)
  let content = findComponent[Box](comp, "tabview-content", recursive = false)
  if tabs.isNil or content.isNil: return
  if comp.hasClass(":bottom"):
    content.left = self.paddingLeft()
    content.top = self.paddingTop()
    tabs.left = self.paddingLeft()
    if tabs.height() != 0:
      tabs.top = comp.height() - tabs.height() - self.paddingBottom() + self.marginTop(tabs)
  else:
    tabs.left = self.paddingLeft()
    tabs.top = self.paddingTop() + self.marginTop(tabs)
    content.left = self.paddingLeft()
    if tabs.height() != 0:
      content.top = tabs.top + tabs.height() - self.marginTop(tabs) + self.marginTop(content)

method resizeChildren*(self: TabViewLayout) =
  let comp = self.component
  let tabs = findComponent[TabBar](comp, "", recursive = false)
  let content = findComponent[Box](comp, "tabview-content", recursive = false)
  if tabs.isNil or content.isNil: return
  let usable = self.usableSize()
  var tabsWidthModifier = 0.0
  if tabs.style.isNil:
    tabs.invalidateComponentStyle()
    tabs.validateComponentStyle()
  if not tabs.style.isNil and tabs.style.marginRight.isSome:
    tabsWidthModifier = tabs.style.marginRight.get()
  tabs.width = usable.width - tabsWidthModifier
  if not comp.autoHeight():
    content.height = usable.height + 1
  if not comp.autoWidth():
    content.width = comp.width()

method usableSize*(self: TabViewLayout): Size =
  result = procCall self.DefaultLayout.usableSize()
  let tabs = findComponent[TabBar](self.component, "", recursive = false)
  if not tabs.isNil and tabs.compHeight.isSome:
    result.height -= tabs.compHeight.get()

method calcAutoSize*(self: TabViewLayout, exclusions: seq[Component] = @[]): Size =
  let tabs = findComponent[TabBar](self.component, "", recursive = false)
  let content = findComponent[Box](self.component, "tabview-content", recursive = false)
  if tabs.isNil or content.isNil:
    return procCall self.DefaultLayout.calcAutoSize(exclusions)
  result = procCall self.DefaultLayout.calcAutoSize(exclusions)
  if content.autoHeight():
    var modifier = 0.0 - self.marginTop(tabs)
    if self.component.hasClass(":bottom"):
      modifier = -1.0 - self.marginTop(tabs)
    result.height = tabs.height() + content.height() + modifier

proc newTabViewBuilder*(tv: TabView): TabViewBuilder =
  TabViewBuilder(component: tv, tabs: nil, content: nil, views: @[])

method create*(self: TabViewBuilder) =
  if self.content.isNil:
    self.content = newBox()
    self.content.id = "tabview-content"
    self.content.addClass("tabview-content")
    self.content.layout = createFromName("vertical")
    self.content.componentTabIndex = 1
    discard self.component.addComponent(self.content)
  if self.tabs.isNil:
    self.tabs = newTabBar()
    self.tabs.id = "tabview-tabs"
    self.tabs.addClass("tabview-tabs")
    self.tabs.componentTabIndex = 0
    discard self.component.addComponent(self.tabs)

proc makeTabButton(self: TabViewBuilder, child: Component): Button =
  let button = newButton()
  if child.disabled: button.disabled = true
  button.behaviours.set("text", toVariant(child.text))
  if child.behaviours.isRegistered("icon"):
    let ic = child.behaviours.get("icon")
    if not ic.isNull: button.behaviours.set("icon", ic)
  let tip = child.behaviours.get("tooltip")
  if not tip.isNull: button.behaviours.set("tooltip", tip)
  if child.id.len > 0: button.id = child.id & "TabButton"
  button

method findComponent*(self: TabViewBuilder, criteria: string, recursive: bool, searchType: string): Component =
  ## pages that were never selected are not attached to the content box yet, but their ids must still resolve
  ## (Haxe gets this from the macro generated id fields)
  for v in self.views:
    if v.isNil: continue
    if criteria.len == 0 or v.id == criteria or v.hasClass(criteria): return v
    if recursive:
      let found = findComponent[Component](v, criteria, recursive)
      if not found.isNil: return found
  nil

method numComponents*(self: TabViewBuilder): Option[int] = some(self.views.len)

method addComponent*(self: TabViewBuilder, child: Component): Component =
  if child == Component(self.content) or child == Component(self.tabs): return nil
  child.parentComponent = self.content      # as in Haxe: pages report the content as their parent
  self.views.add(child)
  discard self.tabs.addComponent(self.makeTabButton(child))
  child

method addComponentAt*(self: TabViewBuilder, child: Component, index: int): Component =
  if child == Component(self.content) or child == Component(self.tabs): return nil
  child.parentComponent = self.content
  self.views.insert(child, index)
  discard self.tabs.addComponentAt(self.makeTabButton(child), index)
  child

method removeComponent*(self: TabViewBuilder, child: Component, dispose: bool = true, invalidate: bool = true): Component =
  if child == Component(self.content) or child == Component(self.tabs): return nil
  let i = self.views.find(child)
  if i == -1: return nil
  if self.currentView == child: self.currentView = nil
  self.views.delete(i)
  if self.content.getComponentIndex(child) != -1:
    discard self.content.removeComponent(child, dispose, invalidate)
  self.tabs.removeTab(i)
  child

method removeComponentAt*(self: TabViewBuilder, index: int, dispose: bool = true, invalidate: bool = true): Component =
  self.tabs.removeComponentAt(index, dispose, invalidate)

method getComponentIndex*(self: TabViewBuilder, child: Component): int = self.views.find(child)

method getComponentAt*(self: TabViewBuilder, index: int): Component =
  if index < 0 or index >= self.views.len: nil else: self.views[index]

# ---- behaviours -------------------------------------------------------------------
type
  TabViewPageIndexBehaviour* = ref object of DataBehaviour
  TabViewTabPositionBehaviour* = ref object of DataBehaviour
  TabViewClosableBehaviour* = ref object of DataBehaviour
  TabViewButtonWidthBehaviour* = ref object of DataBehaviour
  TabViewButtonHeightBehaviour* = ref object of DataBehaviour

method set*(self: TabViewPageIndexBehaviour, value: Variant) =
  if value.toInt() > -1:
    let builder = TabViewBuilder(self.component.compositeBuilder)
    if not builder.tabs.isNil: builder.tabs.selectedIndex = value.toInt()
  procCall self.DataBehaviour.set(value)

method validateData*(self: TabViewPageIndexBehaviour) =
  let tv = TabView(self.component)
  let builder = TabViewBuilder(tv.compositeBuilder)
  let idx = self.value.toInt()
  if idx < 0: return
  if idx > builder.views.len - 1:
    self.value = toVariant(builder.views.len - 1)
    return
  builder.tabs.selectedIndex = idx
  let view = builder.views[idx]
  if not view.isNil:
    if not builder.currentView.isNil: builder.currentView.hide()
    if builder.content.getComponentIndex(view) == -1:
      view.parentComponent = nil
      discard builder.content.addComponent(view)
    else:
      view.show()
    builder.currentView = view
  tv.pageIndexVal = idx
  tv.dispatch(newUIEvent(EventChange))

method validateData*(self: TabViewTabPositionBehaviour) =
  let tv = TabView(self.component)
  let builder = TabViewBuilder(tv.compositeBuilder)
  if builder.tabs.isNil: return
  tv.tabPositionVal = self.value.toString()
  if self.value.toString() == "bottom":
    tv.addClass(":bottom")
    builder.tabs.componentTabIndex = 1
    builder.content.componentTabIndex = 0
  else:
    tv.removeClass(":bottom")
    builder.tabs.componentTabIndex = 0
    builder.content.componentTabIndex = 1
  builder.tabs.tabPosition = self.value.toString()

method validateData*(self: TabViewClosableBehaviour) =
  let tv = TabView(self.component)
  let builder = TabViewBuilder(tv.compositeBuilder)
  tv.closableVal = self.value.toBool()
  if not builder.tabs.isNil: builder.tabs.closable = tv.closableVal

method validateData*(self: TabViewButtonWidthBehaviour) =
  let builder = TabViewBuilder(self.component.compositeBuilder)
  if builder.tabs.isNil or self.value.isNull: return
  builder.tabs.buttonWidthVal = some(self.value.toNumber())
  for b in findComponents[Button](builder.tabs): b.width = self.value.toNumber()

method validateData*(self: TabViewButtonHeightBehaviour) =
  let builder = TabViewBuilder(self.component.compositeBuilder)
  if builder.tabs.isNil or self.value.isNull: return
  builder.tabs.buttonHeightVal = some(self.value.toNumber())
  for b in findComponents[Button](builder.tabs): b.height = self.value.toNumber()

proc registerTabViewBehaviours*(self: TabView) =
  self.behaviours.register("pageIndex", proc(c: ComponentRoot): Behaviour =
    let b = TabViewPageIndexBehaviour(); b.initBehaviour(c); b
  , toVariant(-1))
  self.behaviours.register("tabPosition", proc(c: ComponentRoot): Behaviour =
    let b = TabViewTabPositionBehaviour(); b.initBehaviour(c); b
  , toVariant("top"))
  self.behaviours.register("closable", proc(c: ComponentRoot): Behaviour =
    let b = TabViewClosableBehaviour(); b.initBehaviour(c); b
  , toVariant(false))
  self.behaviours.register("buttonWidth", proc(c: ComponentRoot): Behaviour =
    let b = TabViewButtonWidthBehaviour(); b.initBehaviour(c); b)
  self.behaviours.register("buttonHeight", proc(c: ComponentRoot): Behaviour =
    let b = TabViewButtonHeightBehaviour(); b.initBehaviour(c); b)
  self.behaviours.applyDefaults()

proc wireTabEvents(self: TabView) =
  ## Haxe TabView.Events.register
  let builder = TabViewBuilder(self.compositeBuilder)
  if builder.wired or builder.tabs.isNil: return
  builder.wired = true
  let selfRef = self
  builder.tabs.registerEvent(EventChange, proc(e: UIEvent) =
    selfRef.behaviours.set("pageIndex", toVariant(-1))
    selfRef.behaviours.set("pageIndex", toVariant(builder.tabs.selectedIndex)))
  builder.tabs.registerEvent(EventBeforeChange, proc(e: UIEvent) = selfRef.dispatch(e))
  builder.tabs.registerEvent(EventBeforeClose, proc(e: UIEvent) = selfRef.dispatch(e))
  builder.tabs.registerEvent(EventClose, proc(e: UIEvent) =
    let idx = e.data.toInt()
    if idx >= 0 and idx < builder.views.len:
      let view = builder.views[idx]
      builder.views.delete(idx)
      if builder.content.getComponentIndex(view) != -1:
        discard builder.content.removeComponent(view)
    var ev = newUIEvent(EventClose)
    ev.data = e.data
    selfRef.dispatch(ev))

proc newTabView*(): TabView =
  result = TabView(
    pageIndexVal: -1,
    tabPositionVal: "top",
    closableVal: false
  )
  result.layoutFactory = proc(): Layout = newTabViewLayout()
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder = newTabViewBuilder(TabView(c))
  result.initComponent("TabView")
  result.addTypeClasses("TabView")
  result.registerTabViewBehaviours()
  result.wireTabEvents()

proc pageIndex*(self: TabView): int {.inline.} = self.pageIndexVal
proc `pageIndex=`*(self: TabView, idx: int) {.inline.} =
  self.behaviours.set("pageIndex", toVariant(idx))

proc pageCount*(self: TabView): int =
  TabViewBuilder(self.compositeBuilder).views.len

proc getPage*(self: TabView, index: int): Component =
  TabViewBuilder(self.compositeBuilder).getComponentAt(index)

proc selectedPage*(self: TabView): Component =
  self.getPage(self.pageIndexVal)

proc `selectedPage=`*(self: TabView, page: Component) =
  let i = TabViewBuilder(self.compositeBuilder).views.find(page)
  if i != -1: self.pageIndex = i

proc removePage*(self: TabView, index: int) =
  let b = TabViewBuilder(self.compositeBuilder)
  if index < b.views.len: b.tabs.removeTab(index)

proc tabPosition*(self: TabView): string {.inline.} = self.tabPositionVal
proc `tabPosition=`*(self: TabView, v: string) = self.behaviours.set("tabPosition", toVariant(v))
proc closable*(self: TabView): bool {.inline.} = self.closableVal
proc `closable=`*(self: TabView, v: bool) = self.behaviours.set("closable", toVariant(v))
