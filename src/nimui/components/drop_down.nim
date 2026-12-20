## DropDown selection component presenting popup lists, calendars, and live filtering.

import std/[options, tables, strutils]
import ../core/component
export component
import ../core/composite_builder
import ../core/screen
import ../containers/box
import ../styles/style
import ../actions/action_type
import ../events/action_event
import ../containers/hbox
import ../containers/vbox
import ../containers/list_view
import ../components/button
import ../components/text_field
import ../components/calendar
import ../containers/calendar_view
import ../components/date_helpers
import ../data/data_source
import ../data/array_data_source
import ../util/variant
import ../events/ui_event
import ../events/mouse_event
import ../behaviours/behaviour
import ../behaviours/data_behaviour
import ../behaviours/default_behaviour
import ../call_later

type
  IDropDownHandler* = ref object of RootObj

# --- forward declarations (auto) ---
method component*(self: IDropDownHandler): Component {.base.}
method prepare*(self: IDropDownHandler, wrapper: Box) {.base.}
method reset*(self: IDropDownHandler) {.base.}
method selectedIndex*(self: IDropDownHandler): int {.base.}
method `selectedIndex=`*(self: IDropDownHandler, idx: int) {.base.}
method selectedItem*(self: IDropDownHandler): Variant {.base.}
method `selectedItem=`*(self: IDropDownHandler, item: Variant) {.base.}
method component*(self: IDropDownHandler): Component {.base.} = nil
method prepare*(self: IDropDownHandler, wrapper: Box) {.base.} = discard
method reset*(self: IDropDownHandler) {.base.} = discard
method selectedIndex*(self: IDropDownHandler): int {.base.} = -1
method `selectedIndex=`*(self: IDropDownHandler, idx: int) {.base.} = discard
method selectedItem*(self: IDropDownHandler): Variant {.base.} = newVariant()
method `selectedItem=`*(self: IDropDownHandler, item: Variant) {.base.} = discard
method applyDefault*(self: IDropDownHandler) {.base.} = discard
method pauseEvents*(self: IDropDownHandler) {.base.} = discard
method resumeEvents*(self: IDropDownHandler) {.base.} = discard

type
  DropDown* = ref object of Button
    handlerType*: string
    handlerStyleNames*: string
    dropdownWidthVal*, dropdownHeightVal*: Option[float]
    dropdownSizeVal*: Option[int]
    dropdownHPos*, dropdownVPos*: string
    virtualVal*: bool
    selectedIndexVal*: int
    selectedItemVal*: Variant
    searchableVal*: bool
    searchPromptVal*: string
    popupOpen*: bool

  DDFieldBehaviour* = ref object of DefaultBehaviour
    field*: string
  DDDataSourceBehaviour* = ref object of DefaultBehaviour
  DDSelectedIndexBehaviour* = ref object of DataBehaviour
  DDSelectedItemBehaviour* = ref object of DataBehaviour

  DropDownBuilder* = ref object of CompositeBuilder
    handlerImpl*: IDropDownHandler
    popup*: Box
    screenDown*: proc(e: MouseEvent) {.closure.}
    moveFn*: proc(e: UIEvent) {.closure.}
    overlay*: Component
    searchFieldImpl*: TextField
    lastSearchTerm*: string

proc newDropDown*(text: string = ""): DropDown
proc hideDropDown*(self: DropDown)
proc showDropDown*(self: DropDown)

proc handler*(self: DropDownBuilder): IDropDownHandler

proc itemText(v: Variant): string =
  if v.isObject:
    if v.hasField("text") and not v.getField("text").isNull: return v.getField("text").toString()
    if v.hasField("value") and not v.getField("value").isNull: return v.getField("value").toString()
  v.toString()

proc dataSource*(self: DropDown): DataSource[Variant] =
  let v = self.behaviours.get("dataSource")
  if v.isNull or v.kind != vkDataSource or v.dsVal.isNil:
    let ds = newArrayDataSource[Variant]()
    self.behaviours.set("dataSource", Variant(kindVal: vkDataSource, dsVal: RootRef(ds)))
    return ds
  DataSource[Variant](v.dsVal)

proc builderOf(self: DropDown): DropDownBuilder = DropDownBuilder(self.compositeBuilder)

proc selectedIndex*(self: DropDown): int =
  if not self.isReady: return self.selectedIndexVal
  self.builderOf().handler().selectedIndex
proc `selectedIndex=`*(self: DropDown, idx: int) =
  self.behaviours.set("selectedIndex", toVariant(idx))
proc selectedItem*(self: DropDown): Variant =
  if not self.isReady: return self.selectedItemVal
  self.builderOf().handler().selectedItem
proc `selectedItem=`*(self: DropDown, v: Variant) = self.behaviours.set("selectedItem", v)
proc dropDownOpen*(self: DropDown): bool = self.popupOpen
proc dropdownWidth*(self: DropDown): Option[float] = self.dropdownWidthVal
proc `dropdownWidth=`*(self: DropDown, v: float) = self.behaviours.set("dropdownWidth", toVariant(v))
proc dropdownHeight*(self: DropDown): Option[float] = self.dropdownHeightVal
proc `dropdownHeight=`*(self: DropDown, v: float) = self.behaviours.set("dropdownHeight", toVariant(v))
proc `dropdownSize=`*(self: DropDown, v: int) = self.behaviours.set("dropdownSize", toVariant(v))
proc `dataSource=`*(self: DropDown, ds: DataSource[Variant]) =
  self.behaviours.set("dataSource", Variant(kindVal: vkDataSource, dsVal: RootRef(ds)))

# ------------------------------------------------------------------ list handler
type
  ListDropDownHandler* = ref object of IDropDownHandler
    dropdown*: DropDown
    listView*: ListView
    cachedSelectedIndex*: int
    cachedSelectedItem*: Variant
    eventsPaused*: bool
    listChange*: proc(e: UIEvent) {.closure.}

proc applySelection(self: ListDropDownHandler)

proc createListView(self: ListDropDownHandler) =
  if not self.listView.isNil: return
  let dd = self.dropdown
  let selfRef = self
  self.listView = newListView()
  self.listView.virtual = dd.virtualVal
  self.listView.dataSource = dd.dataSource
  if self.cachedSelectedIndex != -1: self.listView.selectedIndex = self.cachedSelectedIndex
  if dd.id.len > 0:
    self.listView.addClass(dd.id & "-listview")
    self.listView.id = dd.id & "_listview"
  self.listChange = proc(e: UIEvent) = selfRef.applySelection()

proc newListDropDownHandler*(dd: DropDown): ListDropDownHandler =
  ListDropDownHandler(dropdown: dd, cachedSelectedIndex: -1, cachedSelectedItem: newVariant())

method component*(self: ListDropDownHandler): Component =
  self.createListView()
  self.listView

method reset*(self: ListDropDownHandler) =
  if self.listView.isNil: return
  self.listView.dataSource = self.dropdown.dataSource
  self.listView.unregisterEvent(EventChange, self.listChange)
  let idx = self.cachedSelectedIndex
  self.cachedSelectedIndex = -2   # force re-apply
  self.listView.selectedIndex = idx
  self.cachedSelectedIndex = idx
  self.listView.registerEvent(EventChange, self.listChange)

proc indexOfItem(self: ListDropDownHandler, text: string): int =
  result = -1
  let ds = self.dropdown.dataSource
  for i in 0 ..< ds.size():
    let item = ds.getItem(i)
    if item.toString() == text or itemText(item) == text: result = i

method prepare*(self: ListDropDownHandler, wrapper: Box) =
  self.createListView()
  let dd = self.dropdown
  var itemCount = if dd.dropdownSizeVal.isSome: dd.dropdownSizeVal.get() else: 4
  if not self.listView.dataSource.isNil and self.listView.dataSource.size() < itemCount:
    itemCount = self.listView.dataSource.size()
  if itemCount > 0 and dd.dropdownHeightVal.isNone:
    self.listView.behaviours.set("itemCount", toVariant(itemCount))
  self.listView.syncComponentValidation()
  if dd.dropdownWidthVal.isNone:
    wrapper.syncComponentValidation()
    var offset = 0.0
    if not wrapper.layout.isNil: offset = wrapper.layout.paddingLeft() + wrapper.layout.paddingRight()
    if not wrapper.style.isNil:
      offset += wrapper.style.marginLeft.get(0.0) + wrapper.style.marginRight.get(0.0)
    self.listView.width = dd.width() - offset
  else:
    self.listView.width = dd.dropdownWidthVal.get()
  if dd.dropdownHeightVal.isSome: self.listView.height = dd.dropdownHeightVal.get()
  var selIdx = dd.selectedIndex
  if selIdx < 0 and dd.text.len > 0:
    let i = self.indexOfItem(dd.text)
    if i != -1: selIdx = i
  self.listView.unregisterEvent(EventChange, self.listChange)
  self.listView.selectedIndex = selIdx
  self.listView.syncComponentValidation()
  self.listView.registerEvent(EventChange, self.listChange)

method selectedIndex*(self: ListDropDownHandler): int =
  if self.listView.isNil: self.cachedSelectedIndex else: self.listView.selectedIndex

method `selectedIndex=`*(self: ListDropDownHandler, value: int) =
  let dd = self.dropdown
  var data = newVariant()
  var dispatchChanged = false
  if not self.listView.isNil and self.cachedSelectedIndex != value:
    self.cachedSelectedIndex = value
    self.listView.unregisterEvent(EventChange, self.listChange)
    self.listView.selectedIndex = value
    self.listView.registerEvent(EventChange, self.listChange)
  elif self.cachedSelectedIndex != value:
    self.cachedSelectedIndex = value
    dispatchChanged = true
  let ds = dd.dataSource
  if value >= 0 and value < ds.size():
    data = ds.getItem(value)
    let text = itemText(data)
    if dd.behaviours.get("text").toString() != text: dispatchChanged = true
    dd.text = text
    if not self.listView.isNil: dispatchChanged = true
  if dispatchChanged and not self.eventsPaused:
    let ev = newUIEvent(EventChange)
    ev.value = data
    dd.dispatch(ev)

method selectedItem*(self: ListDropDownHandler): Variant =
  if self.listView.isNil:
    let ds = self.dropdown.dataSource
    if self.cachedSelectedIndex >= 0 and self.cachedSelectedIndex < ds.size():
      return ds.getItem(self.cachedSelectedIndex)
    return self.cachedSelectedItem
  self.listView.selectedItem

method `selectedItem=`*(self: ListDropDownHandler, value: Variant) =
  if value.isNull: return
  let idx = self.indexOfItem(itemText(value))
  self.`selectedIndex=`(idx)

method pauseEvents*(self: ListDropDownHandler) = self.eventsPaused = true
method resumeEvents*(self: ListDropDownHandler) =
  let selfRef = self
  callLater(proc() = selfRef.eventsPaused = false)

method applyDefault*(self: ListDropDownHandler) =
  var indexToSelect = 0
  if not self.cachedSelectedItem.isNull:
    let i = self.indexOfItem(itemText(self.cachedSelectedItem))
    if i != -1: indexToSelect = i
  elif self.cachedSelectedIndex != -1:
    indexToSelect = self.cachedSelectedIndex
  self.dropdown.selectedIndex = indexToSelect

proc applySelection(self: ListDropDownHandler) =
  if self.listView.selectedItem.isNull: return
  let dd = self.dropdown
  let item = self.listView.selectedItem
  self.cachedSelectedIndex = self.listView.selectedIndex
  dd.text = itemText(item)
  if not self.eventsPaused:
    dd.hideDropDown()
    let ev = newUIEvent(EventChange)
    ev.value = item
    dd.dispatch(ev)

# ------------------------------------------------------------------ calendar handler (type="date")
type
  CalendarDropDownHandler* = ref object of IDropDownHandler
    dropdown*: DropDown
    calendarView*: CalendarView
    cachedDate*: Option[Date]
    changeCb*: proc(e: UIEvent) {.closure.}

proc newCalendarDropDownHandler*(dd: DropDown): CalendarDropDownHandler =
  CalendarDropDownHandler(dropdown: dd, cachedDate: none(Date))

proc onCalendarChange(self: CalendarDropDownHandler) =
  let d = self.calendarView.selectedDate
  self.cachedDate = some(d)
  self.dropdown.text = format(d)
  self.dropdown.hideDropDown()
  let ev = newUIEvent(EventChange)
  ev.value = toVariant(format(d))
  self.dropdown.dispatch(ev)

method component*(self: CalendarDropDownHandler): Component =
  if self.calendarView.isNil:
    let dd = self.dropdown
    let selfRef = self
    self.calendarView = newCalendarView()
    if dd.id.len > 0:
      self.calendarView.addClass(dd.id & "-calendar")
      self.calendarView.id = dd.id & "_calendar"
    self.changeCb = proc(e: UIEvent) = selfRef.onCalendarChange()
    self.calendarView.registerEvent(EventChange, self.changeCb)
  self.calendarView

method prepare*(self: CalendarDropDownHandler, wrapper: Box) =
  discard self.component()
  let dd = self.dropdown
  if dd.dropdownWidthVal.isSome: self.calendarView.width = dd.dropdownWidthVal.get()
  if dd.dropdownHeightVal.isSome: self.calendarView.height = dd.dropdownHeightVal.get()
  if self.cachedDate.isSome:
    self.calendarView.unregisterEvent(EventChange, self.changeCb)
    self.calendarView.selectedDate = self.cachedDate.get()
    self.calendarView.registerEvent(EventChange, self.changeCb)
  self.calendarView.syncComponentValidation()

method selectedItem*(self: CalendarDropDownHandler): Variant =
  if self.calendarView.isNil:
    return if self.cachedDate.isSome: toVariant(format(self.cachedDate.get())) else: newVariant()
  toVariant(format(self.calendarView.selectedDate))

method `selectedItem=`*(self: CalendarDropDownHandler, value: Variant) =
  if value.isNull: return
  let d = parseDate(value.toString())
  if not self.calendarView.isNil:
    if format(d) == format(self.calendarView.selectedDate):
      self.dropdown.text = format(d)
      return
    self.cachedDate = some(d)
    self.calendarView.selectedDate = d
  else:
    self.cachedDate = some(d)
    self.dropdown.text = format(d)

method applyDefault*(self: CalendarDropDownHandler) =
  self.dropdown.selectedItem = toVariant(format(nowDate()))

# ------------------------------------------------------------------ builder / popup
var dropDownHandlerMap* = initTable[string, proc(dd: DropDown): IDropDownHandler {.closure.}]()
  ## Haxe DropDownBuilder.HANDLER_MAP: handler factories by `type` (e.g. "color" registered by ColorPickerPopup)

proc handler*(self: DropDownBuilder): IDropDownHandler =
  if self.handlerImpl.isNil:
    let dd = DropDown(self.component)
    if dropDownHandlerMap.hasKey(dd.handlerType): self.handlerImpl = dropDownHandlerMap[dd.handlerType](dd)
    elif dd.handlerType == "date": self.handlerImpl = newCalendarDropDownHandler(dd)
    else: self.handlerImpl = newListDropDownHandler(dd)
  self.handlerImpl

method onReady*(self: DropDownBuilder) =
  let dd = DropDown(self.component)
  if dd.behaviours.get("text").toString().len == 0 and (dd.handlerType == "date" or dd.dataSource.size() > 0):
    self.handler().applyDefault()

proc onSearchChange(self: DropDown, e: UIEvent)

proc createSearchField(self: DropDown): TextField =
  ## Haxe DropDownEvents.createSearchField
  let dd = self
  let sf = newTextField()
  sf.registerEvent(EventActionStart, proc(e: ActionEvent) =
    if e.action in {ActionType.Down, ActionType.Up, ActionType.Confirm, ActionType.Press,
                    ActionType.Back, ActionType.Cancel}:
      dd.builderOf().handler().component().dispatch(e))
  sf.id = "dropdown-search-field"
  sf.addClass("dropdown-search-field")
  sf.placeholder = self.searchPromptVal
  sf.registerEvent(EventChange, proc(e: UIEvent) = dd.onSearchChange(e))
  sf

proc searchField*(self: DropDown): TextField =
  let b = self.builderOf()
  if b.searchFieldImpl.isNil: b.searchFieldImpl = self.createSearchField()
  b.searchFieldImpl
proc `searchField=`*(self: DropDown, v: TextField) = self.builderOf().searchFieldImpl = v

proc ensurePopup(self: DropDown): Box =
  let b = self.builderOf()
  if b.popup.isNil:
    let handler = b.handler()
    b.popup = newBox()
    b.popup.addClass("popup")
    b.popup.addClass("dropdown-popup")
    if self.id.len > 0:
      b.popup.addClass(self.id & "-popup")
      b.popup.id = self.id & "_popup"
    else:
      b.popup.id = "dropdown_popup"
    if self.handlerStyleNames.len > 0: b.popup.styleNames = self.handlerStyleNames
    if self.searchableVal:
      let searchContainer = newVBox()
      searchContainer.id = "dropdown-search-container"
      searchContainer.addClass("dropdown-search-container")
      let searchFieldContainer = newHBox()
      searchFieldContainer.id = "dropdown-search-field-container"
      searchFieldContainer.addClass("dropdown-search-field-container")
      discard searchFieldContainer.addComponent(self.searchField())
      let sep = newComponent()
      sep.id = "dropdown-search-field-separator"
      sep.addClass("dropdown-search-field-separator")
      discard searchContainer.addComponent(searchFieldContainer)
      discard searchContainer.addComponent(sep)
      discard searchContainer.addComponent(handler.component())
      discard b.popup.addComponent(searchContainer)
    else:
      discard b.popup.addComponent(handler.component())
    if not self.style.isNil and self.style.fontSize.isSome:
      let hc = handler.component()
      if hc.customStyleRaw.isNil: hc.customStyle = newStyle()
      if hc.customStyle.fontSize != self.style.fontSize:
        hc.customStyle.fontSize = self.style.fontSize
    let filler = newComponent()
    filler.includeInLayout = false
    filler.addClass("dropdown-filler")
    filler.id = "dropdown-filler"
    discard b.popup.addComponent(filler)
  b.popup

proc onSearchChange(self: DropDown, e: UIEvent) =
  ## Haxe DropDownEvents.onSearchChange
  let b = self.builderOf()
  if b.popup.isNil: return
  let sfc = findComponent[TextField](b.popup, "dropdown-search-field")
  if sfc.isNil: return
  let selected = self.selectedItem
  var term = sfc.text
  if term.strip().len == 0: term = ""
  if b.lastSearchTerm == term: return
  b.lastSearchTerm = term
  if term.len == 0:
    self.dataSource.clearFilter()
  else:
    let low = term.toLowerAscii()
    self.dataSource.applyFilter(proc(index: int, item: Variant): bool =
      itemText(item).toLowerAscii().contains(low))
  let h = b.handler()
  if h.isNil: return
  h.prepare(b.popup)
  if not selected.isNull:
    h.pauseEvents()
    self.selectedItem = selected
    h.resumeEvents()

proc applyMargins(wrapper: Box) =
  let ml = if wrapper.style.isNil: 0.0 else: wrapper.style.marginLeft.get(0.0)
  let mt = if wrapper.style.isNil: 0.0 else: wrapper.style.marginTop.get(0.0)
  wrapper.left = wrapper.left + ml
  wrapper.top = wrapper.top + mt

proc showDropDown*(self: DropDown) =
  ## faithful port of Haxe DropDownEvents.showDropDown
  if self.popupOpen: return
  let b = self.builderOf()
  let handler = b.handler()
  if handler.isNil: return
  let wrapper = self.ensurePopup()
  let scr = screen.instance()
  if not self.style.isNil and self.style.mode.isSome and self.style.mode.get() == "mobile":
    if b.overlay.isNil:
      b.overlay = newComponent()
      b.overlay.id = "modal-background"
      b.overlay.addClass("modal-background")
      b.overlay.percentWidth = 100.0
      b.overlay.percentHeight = 100.0
    discard scr.addComponent(b.overlay)
    discard scr.addComponent(wrapper)
    handler.prepare(wrapper)
    wrapper.syncComponentValidation()
    wrapper.validateNow()
    wrapper.left = (scr.width / 2.0) - (wrapper.componentWidth() / 2.0)
    wrapper.top = (scr.height / 2.0) - (wrapper.componentHeight() / 2.0)
  else:
    wrapper.left = self.screenLeft()
    wrapper.top = self.screenTop() + (self.componentHeight() - 1.0)
    wrapper.hide()
    discard scr.addComponent(wrapper)
    handler.prepare(wrapper)
    wrapper.syncComponentValidation()
    wrapper.validateNow()
    wrapper.applyMargins()
    wrapper.show()
    var popupToRight = false
    var popupFromBottom = false
    if self.dropdownHPos == "right" or wrapper.screenLeft() + wrapper.componentWidth() > scr.width:
      let left = wrapper.screenLeft() - wrapper.componentWidth() + self.componentWidth()
      wrapper.left = if left >= 0: left else: (scr.width / 2.0) - (wrapper.componentWidth() / 2.0)
      popupToRight = true
    wrapper.removeClass("popup-from-bottom")
    if self.dropdownVPos == "bottom" or wrapper.screenTop() + wrapper.componentHeight() > scr.height:
      wrapper.addClass("popup-from-bottom")
      wrapper.top = (self.screenTop() - wrapper.componentHeight()) + 1.0
      wrapper.syncComponentValidation()
      wrapper.validateNow()
      wrapper.applyMargins()
      popupFromBottom = true
    var cx = wrapper.width() - self.width()
    let filler = findComponent[Component](wrapper, "dropdown-filler", recursive = false)
    if cx > 0 and not filler.isNil:
      wrapper.addClass("dropdown-popup-expanded")
      if not wrapper.style.isNil:
        cx += wrapper.style.marginLeft.get(0.0)
        cx += wrapper.style.marginRight.get(0.0)
      filler.width = cx
      if popupToRight:
        cx -= 1.0
        filler.left = 1.0
      else:
        cx += 1.0
        filler.left = wrapper.width() - cx
      filler.top = if popupFromBottom: wrapper.componentHeight() - 1.0 else: 0.0
      if filler.style.isNil or filler.style.hidden.isNone or not filler.style.hidden.get():
        filler.hidden = false
    elif not filler.isNil:
      filler.hidden = true
      wrapper.removeClass("dropdown-popup-expanded")
  let dd = self
  b.screenDown = proc(e: MouseEvent) =
    if wrapper.hitTest(e.screenX, e.screenY): return
    if dd.hitTest(e.screenX, e.screenY): return
    dd.hideDropDown()
  scr.registerEvent(EventMouseDown, b.screenDown)
  scr.registerEvent(EventRightMouseDown, b.screenDown)
  b.moveFn = proc(e: UIEvent) = dd.hideDropDown()
  self.registerEvent(EventMove, b.moveFn)
  self.popupOpen = true
  self.dispatch(newUIEvent(EventOpen))

proc hideDropDown*(self: DropDown) =
  if not self.popupOpen: return
  let b = self.builderOf()
  if b.handler().isNil: return
  if not b.popup.isNil:
    let sf = findComponent[TextField](b.popup, "dropdown-search-field")
    if not sf.isNil: sf.focus = false
  if not b.overlay.isNil:
    discard screen.instance().removeComponent(b.overlay)
    b.overlay = nil
  self.selected = false
  if not b.popup.isNil: discard screen.instance().removeComponent(b.popup, dispose = false)
  if not b.screenDown.isNil:
    screen.instance().unregisterEvent(EventMouseDown, b.screenDown)
    screen.instance().unregisterEvent(EventRightMouseDown, b.screenDown)
  if not b.moveFn.isNil: self.unregisterEvent(EventMove, b.moveFn)
  self.popupOpen = false
  self.dispatch(newUIEvent(EventClose))

# ------------------------------------------------------------------ behaviours
method set*(self: DDFieldBehaviour, value: Variant) =
  procCall self.DefaultBehaviour.set(value)
  let dd = DropDown(self.component)
  case self.field
  of "type": dd.handlerType = value.toString()
  of "handlerStyleNames": dd.handlerStyleNames = value.toString()
  of "virtual": dd.virtualVal = value.toBool()
  of "dropdownWidth": dd.dropdownWidthVal = (if value.isNull: none(float) else: some(value.toNumber()))
  of "dropdownHeight": dd.dropdownHeightVal = (if value.isNull: none(float) else: some(value.toNumber()))
  of "dropdownSize": dd.dropdownSizeVal = (if value.isNull: none(int) else: some(int(value.toNumber())))
  of "dropdownHorizontalPosition": dd.dropdownHPos = value.toString()
  of "dropdownVerticalPosition": dd.dropdownVPos = value.toString()
  of "searchable": dd.searchableVal = value.toBool()
  of "searchPrompt": dd.searchPromptVal = value.toString()
  else: discard

method set*(self: DDDataSourceBehaviour, value: Variant) =
  procCall self.DefaultBehaviour.set(value)
  let dd = DropDown(self.component)
  if dd.compositeBuilder.isNil: return
  dd.builderOf().handler().reset()
  if dd.isReady and dd.behaviours.get("text").toString().len == 0 and dd.dataSource.size() > 0:
    dd.selectedIndex = 0

method validateData*(self: DDSelectedIndexBehaviour) =
  DropDown(self.component).builderOf().handler().selectedIndex = self.value.toInt()

method get*(self: DDSelectedIndexBehaviour): Variant =
  let dd = DropDown(self.component)
  if not dd.isReady: return procCall self.DataBehaviour.get()
  toVariant(dd.builderOf().handler().selectedIndex)

method set*(self: DDSelectedIndexBehaviour, value: Variant) =
  let dd = DropDown(self.component)
  if not dd.isReady:
    procCall self.DataBehaviour.set(value)
    return
  if value == self.get(): return
  self.value = value
  dd.builderOf().handler().selectedIndex = value.toInt()

method validateData*(self: DDSelectedItemBehaviour) =
  DropDown(self.component).builderOf().handler().selectedItem = self.value

method get*(self: DDSelectedItemBehaviour): Variant =
  let dd = DropDown(self.component)
  if not dd.isReady: return procCall self.DataBehaviour.get()
  dd.builderOf().handler().selectedItem

method set*(self: DDSelectedItemBehaviour, value: Variant) =
  let dd = DropDown(self.component)
  if not dd.isReady:
    procCall self.DataBehaviour.set(value)
    return
  self.value = value
  dd.builderOf().handler().selectedItem = value

proc setupDropDown*(result: DropDown, typeNames: varargs[string]) =
  ## Haxe DropDown constructor body (callable from sub-classes, i.e. `super()`)
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder = DropDownBuilder(component: c)
  if typeNames.len > 0:
    result.setupButton(proc(): Layout = newButtonLayout(), typeNames)
  else:
    result.setupButton(proc(): Layout = newButtonLayout(), "DropDown", "Button", "InteractiveComponent")
  result.toggle = true
  result.noSelectedChange = true
  for f in ["type", "handlerStyleNames", "virtual", "dropdownWidth", "dropdownHeight", "dropdownSize",
            "dropdownHorizontalPosition", "dropdownVerticalPosition", "searchable", "searchPrompt"]:
    proc mk(name: string): proc(c: ComponentRoot): Behaviour {.closure.} =
      result = proc(c: ComponentRoot): Behaviour =
        let b = DDFieldBehaviour(value: newVariant(), field: name); b.initBehaviour(c); b
    result.behaviours.register(f, mk(f))
  result.behaviours.register("dataSource", proc(c: ComponentRoot): Behaviour =
    let b = DDDataSourceBehaviour(value: newVariant()); b.initBehaviour(c); b)
  result.behaviours.register("selectedIndex", proc(c: ComponentRoot): Behaviour =
    let b = DDSelectedIndexBehaviour(); b.initBehaviour(c); b, toVariant(-1))
  result.behaviours.register("selectedItem", proc(c: ComponentRoot): Behaviour =
    let b = DDSelectedItemBehaviour(); b.initBehaviour(c); b)
  result.behaviours.applyDefaults()
  let dd = result
  dd.registerEvent(EventClick, proc(e: MouseEvent) =
    if dd.selected: dd.showDropDown() else: dd.hideDropDown())

proc newDropDown*(text: string = ""): DropDown =
  result = DropDown(handlerType: "list", dropdownSizeVal: none(int), virtualVal: false, selectedIndexVal: -1,
                    selectedItemVal: newVariant(), searchPromptVal: "Search...")
  setupDropDown(result)
  if text.len > 0: result.text = text
