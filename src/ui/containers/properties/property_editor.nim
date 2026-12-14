## Pluggable property editors for editing text, numbers, colors, booleans, dates, and choices.

import std/[options, tables, strutils]
import ../../core/component
export component
import ../../containers/hbox
import ../../layouts/horizontal_layout
import ../../layouts/layout as layoutMod
import ../../components/text_field
import ../../components/number_stepper
import ../../components/button
import ../../containers/button_bar
import ../../containers/horizontal_button_bar
import ../../components/check_box
import ../../components/drop_down
import ../../components/popups/color_picker_popup
import ../../components/label
import ../../components/date_helpers
import ../../data/data_source
import ../../util/color
import ../../util/variant
import ../../events/ui_event
import ../../events/mouse_event

type
  PropertyConfig* = object
    ## values a Property hands to its editor (Haxe passes the Property itself to applyProperties)
    text*: Option[string]
    min*, max*, step*: Option[float]
    forceStep*: Option[bool]
    precision*: Option[int]

  PropertyEditor* = ref object of HBox
    silent*: bool     ## true while the editor is being primed (data source): no Change propagation

# --- forward declarations (auto) ---
method applyConfig*(self: PropertyEditor, config: Variant) {.base.}
method applyDataSource*(self: PropertyEditor, dataSource: DataSource[Variant]) {.base.}
method applyValue*(self: PropertyEditor, value: Variant) {.base.}
method applyProperties*(self: PropertyEditor, config: PropertyConfig) {.base.}
proc onValueChanged*(self: PropertyEditor, value: Variant)
proc newPropertyEditor*(): PropertyEditor =
  result = PropertyEditor()
  result.layoutFactory = proc(): Layout = newHorizontalLayout()
  result.initComponent("PropertyEditor", "HBox", "Box")
  result.addTypeClasses("PropertyEditor", "HBox", "Box")

method applyConfig*(self: PropertyEditor, config: Variant) {.base.} = discard
method applyDataSource*(self: PropertyEditor, dataSource: DataSource[Variant]) {.base.} = discard
method applyValue*(self: PropertyEditor, value: Variant) {.base.} = discard
method applyProperties*(self: PropertyEditor, config: PropertyConfig) {.base.} = discard

proc onValueChanged*(self: PropertyEditor, value: Variant) =
  if self.silent: return
  var ev = newUIEvent(EventChange)
  ev.value = value

  let prop = self.findAncestorByType("Property")
  if not prop.isNil:
    prop.value = value
    prop.dispatch(ev)

  let grid = self.findAncestorByType("PropertyGrid")
  if not grid.isNil:
    var gridEv = newUIEvent(EventChange)
    gridEv.relatedComponent = prop
    gridEv.value = value
    grid.dispatch(gridEv)

# Concrete Property Editors
type
  PropertyEditorText* = ref object of PropertyEditor
    textField*: TextField

proc newPropertyEditorText*(): PropertyEditorText =
  result = PropertyEditorText()
  result.layoutFactory = proc(): Layout = newHorizontalLayout()
  result.initComponent("PropertyEditorText", "PropertyEditor", "HBox", "Box")
  result.addTypeClasses("PropertyEditorText", "PropertyEditor", "HBox", "Box")
  result.textField = newTextField()
  result.textField.percentWidth = 100.0
  discard result.addComponent(result.textField)

  let selfRef = result
  selfRef.textField.registerEvent(EventChange, proc(e: UIEvent) =
    selfRef.onValueChanged(toVariant(selfRef.textField.text()))
  )

method applyValue*(self: PropertyEditorText, value: Variant) =
  self.textField.text = value.toString()

type
  PropertyEditorOptions* = ref object of PropertyEditor
    buttonBar*: HorizontalButtonBar

proc newPropertyEditorOptions*(): PropertyEditorOptions =
  result = PropertyEditorOptions()
  result.layoutFactory = proc(): Layout = newHorizontalLayout()
  result.initComponent("PropertyEditorOptions", "PropertyEditor", "HBox", "Box")
  result.addTypeClasses("PropertyEditorOptions", "PropertyEditor", "HBox", "Box")
  result.buttonBar = newHorizontalButtonBar()
  result.buttonBar.percentWidth = 100.0
  result.buttonBar.toggle = true
  result.buttonBar.allowUnselection = true
  result.buttonBar.percentWidth = 100.0
  discard result.addComponent(result.buttonBar)

  let selfRef = result
  selfRef.buttonBar.registerEvent(EventChange, proc(e: UIEvent) =
    let idx = selfRef.buttonBar.selectedIndex
    if idx >= 0 and idx < selfRef.buttonBar.childComponents.len:
      selfRef.onValueChanged(toVariant(selfRef.buttonBar.childComponents[idx].text))
    else:
      selfRef.onValueChanged(newVariant())
  )

method applyDataSource*(self: PropertyEditorOptions, dataSource: DataSource[Variant]) =
  self.buttonBar.removeAllComponents()
  if dataSource.isNil: return
  for i in 0 ..< dataSource.size():
    let item = dataSource.getItem(i)
    let label = (if item.kind == vkObject and item.hasField("text"): item.getField("text").toString() else: item.toString())
    let btn = newButton(label)
    btn.percentWidth = 100.0
    discard self.buttonBar.addComponent(btn)

method applyValue*(self: PropertyEditorOptions, value: Variant) =
  if value.isNull:
    self.buttonBar.selectedIndex = -1
    return
  let s = value.toString()
  for i, child in self.buttonBar.childComponents:
    if child of Button and Button(child).text == s:
      self.buttonBar.selectedIndex = i
      break

type
  PropertyEditorList* = ref object of PropertyEditor
    dropDown*: DropDown

proc newPropertyEditorList*(): PropertyEditorList =
  result = PropertyEditorList()
  result.layoutFactory = proc(): Layout = newHorizontalLayout()
  result.initComponent("PropertyEditorList", "PropertyEditor", "HBox", "Box")
  result.addTypeClasses("PropertyEditorList", "PropertyEditor", "HBox", "Box")
  result.dropDown = newDropDown()
  result.dropDown.percentWidth = 100.0
  discard result.addComponent(result.dropDown)

  let selfRef = result
  selfRef.dropDown.registerEvent(EventChange, proc(e: UIEvent) =
    selfRef.onValueChanged(e.value)
  )

method applyDataSource*(self: PropertyEditorList, dataSource: DataSource[Variant]) =
  self.silent = true
  self.dropDown.dataSource = dataSource
  self.dropDown.validateNow()      # let the DropDown settle (auto-selection) before any value is applied
  self.silent = false

method applyValue*(self: PropertyEditorList, value: Variant) =
  self.dropDown.selectedItem = toVariant(value.toString())

type
  PropertyEditorNumber* = ref object of PropertyEditor
    stepper*: NumberStepper

proc newPropertyEditorNumber*(): PropertyEditorNumber =
  result = PropertyEditorNumber()
  result.layoutFactory = proc(): Layout = newHorizontalLayout()
  result.initComponent("PropertyEditorNumber", "PropertyEditor", "HBox", "Box")
  result.addTypeClasses("PropertyEditorNumber", "PropertyEditor", "HBox", "Box")
  result.stepper = newNumberStepper()
  result.stepper.percentWidth = 100.0
  discard result.addComponent(result.stepper)

  let selfRef = result
  selfRef.stepper.registerEvent(EventChange, proc(e: UIEvent) =
    selfRef.onValueChanged(toVariant(selfRef.stepper.pos))
  )

method applyProperties*(self: PropertyEditorNumber, config: PropertyConfig) =
  let b = self.stepper.behaviours
  if config.min.isSome: b.set("min", toVariant(config.min.get()))
  if config.max.isSome: b.set("max", toVariant(config.max.get()))
  if config.step.isSome: b.set("step", toVariant(config.step.get()))
  if config.forceStep.isSome: b.set("forceStep", toVariant(config.forceStep.get()))
  if config.precision.isSome: b.set("precision", toVariant(config.precision.get()))

method applyValue*(self: PropertyEditorNumber, value: Variant) =
  self.stepper.pos = value.toNumber()

type
  PropertyEditorColor* = ref object of PropertyEditor
    colorPicker*: ColorPickerPopup

proc newPropertyEditorColor*(): PropertyEditorColor =
  result = PropertyEditorColor()
  result.layoutFactory = proc(): Layout = newHorizontalLayout()
  result.initComponent("PropertyEditorColor", "PropertyEditor", "HBox", "Box")
  result.addTypeClasses("PropertyEditorColor", "PropertyEditor", "HBox", "Box")
  result.colorPicker = newColorPickerPopup()
  result.colorPicker.percentWidth = 100.0
  discard result.addComponent(result.colorPicker)

  let selfRef = result
  selfRef.colorPicker.registerEvent(EventChange, proc(e: UIEvent) =
    selfRef.onValueChanged(e.value)
  )

method applyValue*(self: PropertyEditorColor, value: Variant) =
  if not value.isNull:
    self.colorPicker.currentColor = fromString(value.toString())

type
  PropertyEditorBoolean* = ref object of PropertyEditor
    checkBox*: CheckBox

proc newPropertyEditorBoolean*(): PropertyEditorBoolean =
  result = PropertyEditorBoolean()
  result.layoutFactory = proc(): Layout = newHorizontalLayout()
  result.initComponent("PropertyEditorBoolean", "PropertyEditor", "HBox", "Box")
  result.addTypeClasses("PropertyEditorBoolean", "PropertyEditor", "HBox", "Box")
  result.checkBox = newCheckBox()
  discard result.addComponent(result.checkBox)

  let selfRef = result
  selfRef.checkBox.registerEvent(EventChange, proc(e: UIEvent) =
    selfRef.onValueChanged(toVariant(selfRef.checkBox.selected))
  )

method applyValue*(self: PropertyEditorBoolean, value: Variant) =
  self.checkBox.selected = value.toBool()

type
  PropertyEditorDate* = ref object of PropertyEditor
    dropDown*: DropDown

proc newPropertyEditorDate*(): PropertyEditorDate =
  result = PropertyEditorDate()
  result.layoutFactory = proc(): Layout = newHorizontalLayout()
  result.initComponent("PropertyEditorDate", "PropertyEditor", "HBox", "Box")
  result.addTypeClasses("PropertyEditorDate", "PropertyEditor", "HBox", "Box")
  result.dropDown = newDropDown()
  result.dropDown.handlerType = "date"
  result.dropDown.percentWidth = 100.0
  discard result.addComponent(result.dropDown)

  let selfRef = result
  selfRef.dropDown.registerEvent(EventChange, proc(e: UIEvent) =
    selfRef.onValueChanged(e.value)
  )

method applyValue*(self: PropertyEditorDate, value: Variant) =
  self.dropDown.text = value.toString()

type
  PropertyEditorFile* = ref object of PropertyEditor
    pathLabel*: Label
    browseButton*: Button

proc newPropertyEditorFile*(): PropertyEditorFile =
  result = PropertyEditorFile()
  result.layoutFactory = proc(): Layout = newHorizontalLayout()
  result.initComponent("PropertyEditorFile", "PropertyEditor", "HBox", "Box")
  result.addTypeClasses("PropertyEditorFile", "PropertyEditor", "HBox", "Box")
  result.percentWidth = 100.0

  result.pathLabel = newLabel("Select file...")
  result.pathLabel.percentWidth = 100.0
  discard result.addComponent(result.pathLabel)

  result.browseButton = newButton("...")
  discard result.addComponent(result.browseButton)

type
  PropertyEditorAction* = ref object of PropertyEditor
    actionButton*: Button

proc newPropertyEditorAction*(buttonText: string = "Execute"): PropertyEditorAction =
  result = PropertyEditorAction()
  result.layoutFactory = proc(): Layout = newHorizontalLayout()
  result.initComponent("PropertyEditorAction", "PropertyEditor", "HBox", "Box")
  result.addTypeClasses("PropertyEditorAction", "PropertyEditor", "HBox", "Box")
  result.actionButton = newButton(buttonText)
  result.actionButton.percentWidth = 100.0
  discard result.addComponent(result.actionButton)

  let selfRef = result
  selfRef.actionButton.registerEvent(EventClick, proc(e: MouseEvent) =
    selfRef.onValueChanged(toVariant(selfRef.actionButton.text))
  )

method applyProperties*(self: PropertyEditorAction, config: PropertyConfig) =
  if config.text.isSome and config.text.get().len > 0: self.actionButton.text = config.text.get()

method applyValue*(self: PropertyEditorAction, value: Variant) =
  self.actionButton.text = value.toString()

type
  PropertyEditorToggle* = ref object of PropertyEditor
    toggleButton*: Button

proc newPropertyEditorToggle*(label: string = ""): PropertyEditorToggle =
  result = PropertyEditorToggle()
  result.layoutFactory = proc(): Layout = newHorizontalLayout()
  result.initComponent("PropertyEditorToggle", "PropertyEditor", "HBox", "Box")
  result.addTypeClasses("PropertyEditorToggle", "PropertyEditor", "HBox", "Box")
  result.toggleButton = newButton(label)
  result.toggleButton.toggle = true
  result.toggleButton.percentWidth = 100.0
  discard result.addComponent(result.toggleButton)

  let selfRef = result
  selfRef.toggleButton.registerEvent(EventChange, proc(e: UIEvent) =
    selfRef.onValueChanged(toVariant(selfRef.toggleButton.selected))
  )

method applyProperties*(self: PropertyEditorToggle, config: PropertyConfig) =
  if config.text.isSome and config.text.get().len > 0: self.toggleButton.text = config.text.get()

method applyValue*(self: PropertyEditorToggle, value: Variant) =
  self.toggleButton.selected = value.toBool()
