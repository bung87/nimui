## ItemPicker embedding a MonthStepper trigger and a month-grid panel
## (port of haxe.ui.components.pickers.MonthPicker + MonthPickerPanel).

import std/[options, times, strutils]
import ../../core/component
export component
import ../../core/xml_hook
import ../../containers/box
import ../../containers/grid
import ../../containers/vbox
import ../../components/label
import ../../components/image
import ../../layouts/vertical_layout
import ../../components/month_stepper
import ../../events/ui_event
import ../../events/mouse_event
import ./item_picker
export item_picker
export vbox

type
  MonthPickerPanel* = ref object of VBox
    monthPicker*: MonthPicker
    monthButtons*: Grid
    yearLabel*: Label
    selectedMonthVal: Option[int]
    selectedYearVal: Option[int]

  MonthPicker* = ref object of ItemPicker
    isMonthDisabled*: proc(month, year: int): bool {.closure.}

  MonthPickerBuilder* = ref object of ItemPickerBuilder
    monthPicker*: MonthPicker
    monthPickerPanel*: MonthPickerPanel

  MonthPickerHandler* = ref object of ItemPickerHandler

const RendererXml = """<hbox id="itemPickerRenderer" style="spacing:0px">
    <month-stepper allowFocus="false" id="monthStepper" width="100%" />
    <box id="itemPickerTrigger" height="100%">
        <image styleName="item-picker-trigger-icon" />
    </box>
</hbox>"""

const PanelXml = """<vbox style="padding: 0px;spacing:0;">
    <hbox width="100%" style="padding:10px;padding-top: 15px;padding-bottom:15px;spacing:10px;">
        <image id="monthDeinc" verticalAlign="center" styleName="month-deinc" />
        <grid id="monthButtons" columns="4" width="100%">
            <button text="{{jan}}" styleName="month-button" width="100%" />
            <button text="{{feb}}" styleName="month-button" width="100%" />
            <button text="{{mar}}" styleName="month-button" width="100%" />
            <button text="{{apr}}" styleName="month-button" width="100%" />
            <button text="{{may}}" styleName="month-button" width="100%" />
            <button text="{{jun}}" styleName="month-button" width="100%" />
            <button text="{{jul}}" styleName="month-button" width="100%" />
            <button text="{{aug}}" styleName="month-button" width="100%" />
            <button text="{{sep}}" styleName="month-button" width="100%" />
            <button text="{{oct}}" styleName="month-button" width="100%" />
            <button text="{{nov}}" styleName="month-button" width="100%" />
            <button text="{{dec}}" styleName="month-button" width="100%" />
        </grid>
        <image id="monthInc" verticalAlign="center" styleName="month-inc" />
    </hbox>
    <label id="yearLabel" width="100%" horizontalAlign="center" style="text-align:center;padding: 5px;" />
</vbox>"""

# ---------------------------------------------------------------- MonthPicker
proc monthStepper*(self: MonthPicker): MonthStepper = findComponent[MonthStepper](self, "monthStepper")

proc selectedMonth*(self: MonthPicker): Option[int] =
  let s = self.monthStepper
  if s.isNil or s.selectedMonthVal.isNone: none(int) else: some(s.selectedMonth)
proc `selectedMonth=`*(self: MonthPicker, value: int) = self.monthStepper.selectedMonth = value
proc selectedYear*(self: MonthPicker): Option[int] =
  let s = self.monthStepper
  if s.isNil or s.selectedYearVal.isNone: none(int) else: some(s.selectedYear)
proc `selectedYear=`*(self: MonthPicker, value: int) = self.monthStepper.selectedYear = value
proc allowFutureDates*(self: MonthPicker): bool = self.monthStepper.allowFutureDates
proc `allowFutureDates=`*(self: MonthPicker, value: bool) = self.monthStepper.allowFutureDates = value

# ---------------------------------------------------------------- panel
proc isDisabled(self: MonthPickerPanel, index: int): bool =
  let year = self.selectedYearVal.get(0)
  if not self.monthPicker.isMonthDisabled.isNil:
    result = self.monthPicker.isMonthDisabled(index, year)
  let maxDate = self.monthPicker.monthStepper.maxDate
  if maxDate.isSome:
    let md = maxDate.get()
    if year > md.year: result = true
    elif year == md.year and index > int(md.month) - 1: result = true

proc refreshButtons(self: MonthPickerPanel) =
  var index = 0
  for button in self.monthButtons.childComponents:
    if self.selectedMonthVal != some(index): button.removeClass("selected") else: button.addClass("selected")
    button.disabled = self.isDisabled(index)
    inc index

proc selectedMonth*(self: MonthPickerPanel): Option[int] = self.selectedMonthVal
proc `selectedMonth=`*(self: MonthPickerPanel, value: Option[int]) =
  self.selectedMonthVal = value
  self.refreshButtons()

proc selectedYear*(self: MonthPickerPanel): Option[int] = self.selectedYearVal
proc `selectedYear=`*(self: MonthPickerPanel, value: Option[int]) =
  if self.selectedYearVal != value:
    self.selectedYearVal = value
    self.yearLabel.text = if value.isSome: $value.get() else: "null"
    self.refreshButtons()

proc makeMonthClick(self: MonthPickerPanel): proc(e: MouseEvent) =
  result = proc(e: MouseEvent) =
    let index = self.monthButtons.getComponentIndex(Component(e.target))
    self.selectedMonth = some(index)
    self.dispatch(newUIEvent(EventChange))

proc newMonthPickerPanel*(): MonthPickerPanel =
  result = MonthPickerPanel()
  result.initComponent("MonthPickerPanel", "VBox", "Box")
  result.addTypeClasses("MonthPickerPanel", "VBox", "Box")
  Box(result).registerBoxBehaviours()
  let tree = buildXml(PanelXml)
  result.layout = newVerticalLayout()
  result.applyInlineStyle("padding: 0px;spacing:0;")
  for c in tree.childComponents: discard result.addComponent(c)
  result.monthButtons = findComponent[Grid](result, "monthButtons")
  result.yearLabel = findComponent[Label](result, "yearLabel")
  let click = result.makeMonthClick()
  for button in result.monthButtons.childComponents:
    button.registerEvent(EventClick, click)
  # improvement over Haxe (the arrow images have no handlers there): step the year
  let selfRef = result
  proc stepYear(delta: int): proc(e: MouseEvent) =
    result = proc(e: MouseEvent) =
      let y = selfRef.selectedYearVal.get(now().year) + delta
      if delta > 0 and not selfRef.monthPicker.isNil:
        let md = selfRef.monthPicker.monthStepper.maxDate
        if md.isSome and y > md.get().year: return
      selfRef.selectedYear = some(y)
  findComponent[Component](result, "monthDeinc").registerEvent(EventClick, stepYear(-1))
  findComponent[Component](result, "monthInc").registerEvent(EventClick, stepYear(1))

# ---------------------------------------------------------------- builder & handler
method create*(self: MonthPickerBuilder) =
  procCall self.ItemPickerBuilder.create()
  let renderer = buildXml(RendererXml)
  discard self.monthPicker.addComponent(renderer)
  self.monthPickerPanel = newMonthPickerPanel()
  discard self.monthPicker.addComponent(self.monthPickerPanel)

method cssName*(self: MonthPickerBuilder): string = "month-picker"

method onPanelShown*(self: MonthPickerHandler) =
  let mp = MonthPicker(self.picker)
  let panel = MonthPickerPanel(self.panel)
  panel.monthPicker = mp
  panel.selectedYear = mp.selectedYear
  panel.selectedMonth = mp.selectedMonth

method onPanelSelection*(self: MonthPickerHandler, event: UIEvent) =
  let mp = MonthPicker(self.picker)
  let panel = MonthPickerPanel(self.panel)
  if panel.selectedYear.isSome: mp.selectedYear = panel.selectedYear.get()
  if panel.selectedMonth.isSome: mp.selectedMonth = panel.selectedMonth.get()

proc newMonthPicker*(): MonthPicker =
  result = MonthPicker(selectionType: "dropPanel", panelPosition: "auto", panelOrigin: "auto",
                       panelWidth: some(300.0), panelSelectionEventName: "change")
  result.handlerFactory = proc(): ItemPickerHandler = MonthPickerHandler()
  result.builderFactory = proc(ip: ItemPicker): ItemPickerBuilder =
    let b = MonthPickerBuilder(monthPicker: MonthPicker(ip))
    initItemPickerBuilder(b, ip)
    b
  setupItemPicker(result, "MonthPicker", "ItemPicker", "InteractiveComponent")
  # @:bind(monthStepper, CHANGE): re-dispatch stepper changes from the picker
  let selfRef = result
  result.monthStepper.registerEvent(EventChange, proc(e: UIEvent) = selfRef.dispatch(e))
