## Individual key-value property row: a label container plus a typed PropertyEditor created from `type`
## (port of haxe.ui.containers.properties.Property incl. lazy editor creation, data source and value).

import std/[options, strutils]
import ../../core/component
export component
import ../../core/composite_builder
import ../../containers/hbox
import ../../components/label
import ../../data/data_source
import ../../data/array_data_source
import ../../util/variant
import ../../behaviours/behaviour
import ../../behaviours/data_behaviour
import ../../behaviours/default_behaviour
import ../../core/component_root
import ../../layouts/horizontal_layout
import ../../layouts/layout as layoutMod
import ./property_editor
import ./property_grid
export default_behaviour
export data_behaviour
export property_editor

type
  Property* = ref object of HBox
    typeVal*: string
    minVal*, maxVal*, stepVal*: Option[float]
    forceStepVal*: Option[bool]
    precisionVal*: Option[int]

  PropertyBuilder* = ref object of CompositeBuilder
    editor*: PropertyEditor
    hasDataSource*: bool
    labelContainer*: HBox
    pendingValue: Variant

  PropertyLabelBehaviour* = ref object of DefaultBehaviour
  PropertyValueBehaviour* = ref object of DataBehaviour
  PropertyDataSourceBehaviour* = ref object of DefaultBehaviour

proc builderOf(self: Property): PropertyBuilder = PropertyBuilder(self.compositeBuilder)

proc editor*(self: Property): PropertyEditor = self.builderOf.editor
proc labelContainer*(self: Property): HBox = self.builderOf.labelContainer

proc config(self: Property): PropertyConfig =
  PropertyConfig(text: (if self.text.len > 0: some(self.text) else: none(string)),
                 min: self.minVal, max: self.maxVal, step: self.stepVal,
                 forceStep: self.forceStepVal, precision: self.precisionVal)

# ------------------------------------------------------------ behaviours
method set*(self: PropertyLabelBehaviour, value: Variant) =
  procCall self.DefaultBehaviour.set(value)
  let b = Property(self.component).builderOf
  if not b.labelContainer.isNil:
    let lbl = findComponent[Label](b.labelContainer, "", true)
    if not lbl.isNil: lbl.text = value.toString()

proc applyValue*(self: PropertyBuilder, value: Variant) =
  if not self.editor.isNil: self.editor.applyValue(value)
  else: self.pendingValue = value

method validateData*(self: PropertyValueBehaviour) =
  Property(self.component).builderOf.applyValue(self.value)

method get*(self: PropertyDataSourceBehaviour): Variant =
  if self.value.isNull:
    Property(self.component).builderOf.hasDataSource = true
    self.value = Variant(kindVal: vkDataSource, dsVal: RootRef(DataSource[Variant](newArrayDataSource[Variant]())))
  self.value

method set*(self: PropertyDataSourceBehaviour, value: Variant) =
  procCall self.DefaultBehaviour.set(value)
  let b = Property(self.component).builderOf
  b.hasDataSource = true
  if not b.editor.isNil and not value.isNull:
    b.editor.applyDataSource(DataSource[Variant](value.dsVal))

# ------------------------------------------------------------ builder
method create*(self: PropertyBuilder) =
  self.labelContainer = newHBox()
  self.labelContainer.addClass("property-label-container")
  let label = newLabel()
  label.text = ""
  label.addClass("property-label")
  discard self.labelContainer.addComponent(label)
  discard self.component.addComponent(self.labelContainer)

method onInitialize*(self: PropertyBuilder) =
  let p = Property(self.component)
  self.editor = createEditor(p.typeVal)
  self.editor.applyProperties(p.config)
  discard p.addComponent(self.editor)
  if self.hasDataSource:
    let ds = p.behaviours.get("dataSource")
    if not ds.isNull: self.editor.applyDataSource(DataSource[Variant](ds.dsVal))
  if not self.pendingValue.isNull:
    self.editor.applyValue(self.pendingValue)

method addComponent*(self: PropertyBuilder, child: Component): Component =
  if child.hasClass("property-label-container"): return nil
  if child of PropertyEditor: return nil
  # a custom child replaces the label
  self.labelContainer.removeAllComponents()
  child.percentWidth = 100.0
  self.labelContainer.addComponent(child)

# ------------------------------------------------------------ component
proc label*(self: Property): string {.inline.} = self.behaviours.get("label").toString()
proc `label=`*(self: Property, val: string) {.inline.} = self.behaviours.set("label", toVariant(val))

proc propType*(self: Property): string = self.typeVal
proc `propType=`*(self: Property, val: string) = self.typeVal = val

proc newProperty*(label: string = "", propType: string = "text"): Property =
  result = Property(typeVal: propType)
  result.layoutFactory = proc(): Layout = newHorizontalLayout()
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder =
    PropertyBuilder(component: c, pendingValue: newVariant())
  result.initComponent("Property", "HBox", "Box")
  result.addTypeClasses("Property", "HBox", "Box")
  result.behaviours.register("label", proc(c: ComponentRoot): Behaviour =
    let b = PropertyLabelBehaviour(); b.initBehaviour(c); b)
  result.behaviours.register("value", proc(c: ComponentRoot): Behaviour =
    let b = PropertyValueBehaviour(); b.initBehaviour(c); b)
  result.behaviours.register("dataSource", proc(c: ComponentRoot): Behaviour =
    let b = PropertyDataSourceBehaviour(); b.initBehaviour(c); b)
  if label.len > 0: result.label = label
