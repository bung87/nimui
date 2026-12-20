## Virtualized list view rendering scalable collections with selection models and item recycling.

import std/[options, tables]
import ../constants/selection_mode
import ../core/component
import ../events/action_event
import ../actions/action_type
export component
import ../core/interactive_component
import ../core/item_renderer
import ../core/screen
import ../containers/box
import ../core/composite_builder
import ../containers/scroll_view
import ../components/vertical_scroll
import ../layouts/layout as layoutMod
import ../layouts/vertical_virtual_layout
import ../layouts/layout_factory
import ../data/data_source
import ../data/array_data_source
import ../util/variant
import ../events/ui_event
import ../events/mouse_event
import ../events/item_event
import ../events/scroll_event
import ../events/keyboard_event
import ../util/timer
import ../behaviours/behaviour
import ../behaviours/data_behaviour
import ../behaviours/default_behaviour
export data_behaviour

type
  ListView* = ref object of ScrollView
    selectionModeVal*: SelectionMode
    selectedIndicesVal*: seq[int]
    longPressSelectionTimeVal*: int
    longPressConsumed*: bool
    itemRendererVal*: ItemRenderer

  ListViewBuilder* = ref object of ScrollViewBuilder

proc newListView*(): ListView
proc onListMouseDown(self: ListView, e: MouseEvent)
proc onListClick(self: ListView, e: MouseEvent)
proc selectedIndices*(self: ListView): seq[int] {.inline.}
proc `selectedIndices=`*(self: ListView, indices: seq[int])

# Builder
# --- forward declarations (auto) ---
method create*(self: ListViewBuilder)
proc dataSource*(self: ListView): DataSource[Variant]
proc `dataSource=`*(self: ListView, ds: DataSource[Variant])
proc selectedIndex*(self: ListView): int {.inline.}
proc `selectedIndex=`*(self: ListView, idx: int)
proc selectedItem*(self: ListView): Variant
proc newListViewBuilder*(lv: ListView): ListViewBuilder =
  ListViewBuilder(component: lv, contents: nil, contentsLayoutName: "absolute")

method create*(self: ListViewBuilder) =
  let lv = ListView(self.component)
  self.createContentContainer(if lv.virtualVal: "absolute" else: "vertical")
  if not self.contents.isNil: self.contents.addClass("listview-contents")

# Behaviours
type
  ListViewDataSourceBehaviour* = ref object of DataBehaviour

method set*(self: ListViewDataSourceBehaviour, value: Variant) =
  procCall self.DataBehaviour.set(value)
  let lv = ListView(self.component)
  if not value.isNull and not value.dsVal.isNil:
    let ds = DataSource[Variant](value.dsVal)
    ds.onDataSourceChange = proc() =
      lv.invalidateComponentLayout()
  lv.invalidateComponentLayout()

method get*(self: ListViewDataSourceBehaviour): Variant =
  if self.value.isNull:
    self.value = Variant(kindVal: vkDataSource, dsVal: RootRef(newArrayDataSource[Variant]()))
  self.value

type
  ListViewSelectedIndicesBehaviour* = ref object of DataBehaviour

proc ensureItemTopVisible(lv: ListView, itemTop, itemHeight: float) =
  ## Haxe ListViewBuilder.ensureVisible / ensureVirtualItemVisible
  let vscroll = findComponent[VerticalScroll](lv, "", recursive = false)
  if vscroll.isNil: return
  let contents = findComponent[Component](lv, "scrollview-contents", recursive = false)
  if contents.isNil or contents.componentClipRect.isNil: return
  let vpos = vscroll.pos
  let clipH = contents.componentClipRect.height
  if itemTop + itemHeight > vpos + clipH:
    vscroll.pos = (itemTop + itemHeight) - clipH
  elif itemTop < vpos:
    vscroll.pos = itemTop

method validateData*(self: ListViewSelectedIndicesBehaviour) =
  let lv = ListView(self.component)
  let cont = findComponent[Component](lv, "scrollview-contents", recursive = false)
  if not cont.isNil:
    for child in cont.childComponents:
      if child of ItemRenderer:
        let r = ItemRenderer(child)
        if r.itemIndex in lv.selectedIndicesVal:
          r.addClass(":selected")
          if not lv.virtualVal: ensureItemTopVisible(lv, r.top, r.height())
        else:
          r.removeClass(":selected")
  if lv.virtualVal and not lv.layout.isNil and lv.layout of VerticalVirtualLayout:
    let itemH = VerticalVirtualLayout(lv.layout).itemHeight()
    for i in lv.selectedIndicesVal: ensureItemTopVisible(lv, float(i) * itemH, itemH)

  if lv.selectedIndicesVal.len != 0:
    lv.dispatch(newUIEvent(EventChange))

proc registerListViewBehaviours*(self: ListView) =
  self.behaviours.register("dataSource", proc(c: ComponentRoot): Behaviour =
    let b = ListViewDataSourceBehaviour(); b.initBehaviour(c); b
  )
  self.behaviours.register("selectedIndices", proc(c: ComponentRoot): Behaviour =
    let b = ListViewSelectedIndicesBehaviour(); b.initBehaviour(c); b
  )
  # properties read by the virtual layout
  self.behaviours.register("virtual", proc(c: ComponentRoot): Behaviour = newDefaultBehaviour(c), toVariant(true))
  self.behaviours.register("itemWidth", proc(c: ComponentRoot): Behaviour = newDefaultBehaviour(c), toVariant(0.0))
  self.behaviours.register("itemHeight", proc(c: ComponentRoot): Behaviour = newDefaultBehaviour(c), toVariant(0.0))
  self.behaviours.register("itemCount", proc(c: ComponentRoot): Behaviour = newDefaultBehaviour(c), toVariant(0))
  self.behaviours.register("variableItemSize", proc(c: ComponentRoot): Behaviour = newDefaultBehaviour(c), toVariant(false))


# ---------------------------------------------------------------- selection (port of the Haxe list/table events)
proc rendererAt(self: ListView, x, y: float): ItemRenderer =
  for c in self.findComponentsUnderPoint(x, y):
    if c of ItemRenderer: return ItemRenderer(c)
  nil

proc interactiveUnder(self: ListView, x, y: float): bool =
  ## Haxe: an InteractiveComponent with allowInteraction under the pointer keeps the click for itself
  for c in self.findComponentsUnderPoint(x, y):
    if c of InteractiveComponent and InteractiveComponent(c).allowInteraction and c != Component(self): return true
  false

proc toggleSelection(self: ListView, index: int) =
  var cur = self.selectedIndicesVal
  let i = cur.find(index)
  if i == -1: cur.add index else: cur.delete(i)
  self.selectedIndices = cur

proc selectRange(self: ListView, fromIndex, toIndex: int) =
  var r: seq[int]
  for i in fromIndex .. toIndex: r.add i
  self.selectedIndices = r

proc onListClick(self: ListView, e: MouseEvent) =
  if self.longPressConsumed:
    self.longPressConsumed = false
    return
  let r = self.rendererAt(e.screenX, e.screenY)
  if r.isNil: return
  # clicks on e.g. a checkbox / button inside the renderer are theirs
  for c in self.findComponentsUnderPoint(e.screenX, e.screenY):
    if c of InteractiveComponent and InteractiveComponent(c).allowInteraction and c != Component(self) and
       not (c of ItemRenderer) and not (c of ListView):
      return
  case self.selectionModeVal
  of SelectionMode.Disabled: discard
  of SelectionMode.OneItem:
    self.selectedIndex = r.itemIndex
  of SelectionMode.OneItemRepeated:
    self.selectedIndices = @[r.itemIndex]
  of SelectionMode.Multiple, SelectionMode.MultipleModifierKey, SelectionMode.MultipleClickModifierKey:
    if e.ctrlKey:
      self.toggleSelection(r.itemIndex)
    elif e.shiftKey:
      let sel = self.selectedIndicesVal
      var fromIndex = if sel.len > 0: sel[^1] else: 0
      var toIndex = r.itemIndex
      if fromIndex < toIndex:
        for i in sel:
          if i < fromIndex: fromIndex = i
      else:
        swap(fromIndex, toIndex)
      self.selectRange(fromIndex, toIndex)
    elif self.selectionModeVal == SelectionMode.Multiple or self.selectionModeVal == SelectionMode.MultipleClickModifierKey:
      self.selectedIndex = r.itemIndex
  of SelectionMode.MultipleLongPress:
    if self.selectedIndicesVal.len > 0: self.toggleSelection(r.itemIndex)

proc startLongPress(self: ListView, e: MouseEvent, renderer: ItemRenderer) =
  var curX = e.screenX
  var curY = e.screenY
  let startX = e.screenX
  let startY = e.screenY
  var timer: Timer = nil
  let scr = screen.instance()
  var onMove: proc(ev: MouseEvent)
  var onUp: proc(ev: MouseEvent)
  onMove = proc(ev: MouseEvent) =
    curX = ev.screenX; curY = ev.screenY
  onUp = proc(ev: MouseEvent) =
    if not timer.isNil:
      timer.stop(); timer = nil
    scr.unregisterEvent(EventMouseMove, onMove)
    scr.unregisterEvent(EventMouseUp, onUp)
  scr.registerEvent(EventMouseMove, onMove)
  scr.registerEvent(EventMouseUp, onUp)
  timer = delay(proc() =
    if timer.isNil: return
    timer = nil
    let dx = curX - startX
    let dy = curY - startY
    if renderer.hitTest(curX, curY) and (dx * dx + dy * dy) < 100.0 * 4.0:   # < 2 rem
      self.toggleSelection(renderer.itemIndex)
      self.longPressConsumed = true      # the following click must not toggle again
  , self.longPressSelectionTimeVal)

proc onListMouseDown(self: ListView, e: MouseEvent) =
  self.focus = true
  if self.selectionModeVal == SelectionMode.MultipleLongPress and self.selectedIndicesVal.len == 0:
    let r = self.rendererAt(e.screenX, e.screenY)
    if not r.isNil: self.startLongPress(e, r)

proc onListAction(self: ListView, e: ActionEvent) =
  ## Haxe ListView.Events.onActionStart (TableView.Events additionally scrolls horizontally by 10)
  let ds = self.dataSource()
  case e.action
  of ActionType.Down:
    if ds.isNil or ds.size() == 0: return
    if self.selectedIndex < 0: self.selectedIndex = 0
    else:
      var n = self.selectedIndex + 1
      if n > ds.size() - 1: n = 0
      self.selectedIndex = n
    e.repeater = true
  of ActionType.Up:
    if ds.isNil or ds.size() == 0: return
    if self.selectedIndex < 0: self.selectedIndex = ds.size() - 1
    else:
      var n = self.selectedIndex - 1
      if n < 0: n = ds.size() - 1
      self.selectedIndex = n
    e.repeater = true
  of ActionType.Left:
    if self.actionHScrollStep > 0: self.hscrollPos = self.hscrollPos - self.actionHScrollStep; e.repeater = true
  of ActionType.Right:
    if self.actionHScrollStep > 0: self.hscrollPos = self.hscrollPos + self.actionHScrollStep; e.repeater = true
  else: discard

proc setupListView*(result: ListView, layoutFactory: LayoutFactory, builderFactory: proc(c: Component): CompositeBuilder {.closure.},
                    typeNames: varargs[string]) =
  result.selectionModeVal = SelectionMode.OneItem
  result.selectedIndicesVal = @[]
  result.longPressSelectionTimeVal = 500
  result.itemRendererVal = nil
  result.virtualVal = true
  result.layoutFactory = layoutFactory
  result.compositeBuilderFactory = builderFactory
  result.initInteractiveComponent()
  result.addTypeClasses(typeNames)
  result.registerListViewBehaviours()
  result.svEvents = newScrollViewEvents(result)
  result.svEvents.register()


  # Interaction and item selection (Haxe ListView.Events.onRendererClick / onRendererMouseDown / actions)
  let selfRef = result
  selfRef.registerEvent(EventMouseDown, proc(e: MouseEvent) = selfRef.onListMouseDown(e))
  selfRef.registerEvent(EventClick, proc(e: MouseEvent) = selfRef.onListClick(e))
  selfRef.actionOverride = proc(e: ActionEvent) = selfRef.onListAction(e)

proc newListView*(): ListView =
  result = ListView()
  result.setupListView(proc(): Layout = newVerticalVirtualLayout(),
                       proc(c: Component): CompositeBuilder = newListViewBuilder(ListView(c)),
                       "ListView", "ScrollView", "InteractiveComponent")

proc dataSource*(self: ListView): DataSource[Variant] =
  let v = self.behaviours.get("dataSource")
  if not v.isNull and not v.dsVal.isNil:
    DataSource[Variant](v.dsVal)
  else:
    nil

proc `dataSource=`*(self: ListView, ds: DataSource[Variant]) =
  self.behaviours.set("dataSource", Variant(kindVal: vkDataSource, dsVal: RootRef(ds)))

proc selectedIndices*(self: ListView): seq[int] {.inline.} =
  self.selectedIndicesVal

proc `selectedIndices=`*(self: ListView, indices: seq[int]) =
  self.selectedIndicesVal = indices
  self.behaviours.set("selectedIndices", toVariant($indices))

proc selectedIndex*(self: ListView): int {.inline.} =
  if self.selectedIndicesVal.len > 0: self.selectedIndicesVal[^1] else: -1

proc `selectedIndex=`*(self: ListView, idx: int) =
  if idx == -1: self.selectedIndices = @[]
  else: self.selectedIndices = @[idx]

proc selectedItem*(self: ListView): Variant =
  let idx = self.selectedIndex
  let ds = self.dataSource()
  if not ds.isNil and idx >= 0 and idx < ds.size():
    ds.getItem(idx)
  else:
    newVariant()

proc virtual*(self: ListView): bool {.inline.} = self.virtualVal
proc `virtual=`*(self: ListView, v: bool) =
  if self.virtualVal == v: return
  self.virtualVal = v
  self.behaviours.set("virtual", toVariant(v))
  # the content container is created in the constructor (virtual defaults to true): switch its layout
  let b = ListViewBuilder(self.compositeBuilder)
  if not b.isNil and not b.contents.isNil:
    let want = if v: "absolute" else: "vertical"
    if b.contentsLayoutName != want:
      b.contents.layout = createFromName(want)
      b.contentsLayoutName = want
  self.invalidateComponentLayout()

proc selectedItems*(self: ListView): seq[Variant] =
  let ds = self.dataSource()
  if ds.isNil: return
  for i in self.selectedIndicesVal:
    if i >= 0 and i < ds.size(): result.add ds.getItem(i)

proc `selectedItems=`*(self: ListView, items: seq[Variant]) =
  let ds = self.dataSource()
  var idx: seq[int]
  if not ds.isNil:
    for it in items:
      let i = ds.indexOf(it)
      if i != -1: idx.add i
  self.selectedIndices = idx

proc `selectedItem=`*(self: ListView, item: Variant) =
  let ds = self.dataSource()
  if ds.isNil: return
  let i = ds.indexOf(item)
  if i != -1 and self.selectedIndicesVal.find(i) == -1: self.selectedIndices = @[i]

proc selectionMode*(self: ListView): SelectionMode {.inline.} = self.selectionModeVal
proc `selectionMode=`*(self: ListView, mode: SelectionMode) =
  ## Haxe SelectionModeBehaviour.validateData: tighten an existing selection to the new mode
  self.selectionModeVal = mode
  let sel = self.selectedIndicesVal
  if sel.len == 0: return
  case mode
  of SelectionMode.Disabled: self.selectedIndices = @[]
  of SelectionMode.OneItem:
    if sel.len > 1: self.selectedIndices = @[sel[0]]
  else: discard

proc longPressSelectionTime*(self: ListView): int {.inline.} = self.longPressSelectionTimeVal
proc `longPressSelectionTime=`*(self: ListView, ms: int) = self.longPressSelectionTimeVal = ms

proc variableItemSize*(self: ListView): bool = self.behaviours.get("variableItemSize").toBool()
proc `variableItemSize=`*(self: ListView, v: bool) =
  self.behaviours.set("variableItemSize", toVariant(v))
  self.invalidateComponentLayout()
