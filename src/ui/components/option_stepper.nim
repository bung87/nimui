## Stepper cycling through the items of a data source (port of haxe.ui.components.OptionStepper).

import std/[options, strutils]
import ../core/component
export component
import ../core/interactive_component
import ../core/composite_builder
import ../components/button
import ../components/label
import ../geom/size as geomSize
import ../layouts/default_layout
import ../layouts/layout as layoutMod
import ../styles/style
import ../data/data_source
import ../data/array_data_source
import ../util/variant
import ../events/ui_event
import ../events/mouse_event
import ../behaviours/behaviour
import ../behaviours/data_behaviour
import ../behaviours/default_behaviour
export interactive_component
export default_layout
export data_behaviour

type
  OptionStepper* = ref object of InteractiveComponent
  OptionStepperLayout* = ref object of DefaultLayout
  OptionStepperBuilder* = ref object of CompositeBuilder

  OSDataSourceBehaviour* = ref object of DefaultBehaviour
  OSSelectedIndexBehaviour* = ref object of DataBehaviour
  OSSelectedItemBehaviour* = ref object of DataBehaviour

proc newOptionStepper*(): OptionStepper

proc dataSource*(self: OptionStepper): DataSource[Variant] =
  let v = self.behaviours.get("dataSource")
  if not v.isNull and v.kind == vkDataSource and not v.dsVal.isNil: DataSource[Variant](v.dsVal) else: nil

proc `dataSource=`*(self: OptionStepper, ds: DataSource[Variant]) =
  self.behaviours.set("dataSource", Variant(kindVal: vkDataSource, dsVal: RootRef(ds)))
  self.behaviours.set("selectedIndex", toVariant(0))
  self.invalidateComponentData()

proc selectedIndex*(self: OptionStepper): int = self.behaviours.get("selectedIndex").toInt()
proc `selectedIndex=`*(self: OptionStepper, idx: int) = self.behaviours.set("selectedIndex", toVariant(idx))

proc itemText(v: Variant): string =
  if v.isObject:
    if v.hasField("value") and not v.getField("value").isNull: return v.getField("value").toString()
    if v.hasField("text") and not v.getField("text").isNull: return v.getField("text").toString()
  v.toString()

proc selectedItem*(self: OptionStepper): Variant =
  let ds = self.dataSource
  if ds.isNil or ds.size() == 0: newVariant() else: ds.getItem(self.selectedIndex)

proc `selectedItem=`*(self: OptionStepper, v: Variant) = self.behaviours.set("selectedItem", v)

proc valueLabel(c: Component): Label = findComponent[Label](c, "value")

method validateData*(self: OSSelectedIndexBehaviour) =
  let st = OptionStepper(self.component)
  let ds = st.dataSource
  if ds.isNil: return
  let idx = self.value.toInt()
  if idx < 0 or idx >= ds.size(): return
  let lbl = valueLabel(st)
  if not lbl.isNil: lbl.text = itemText(ds.getItem(idx))
  let ev = newUIEvent(EventChange)
  ev.previousValue = self.previousValue
  ev.value = self.value
  st.dispatch(ev)

method validateData*(self: OSSelectedItemBehaviour) =
  let st = OptionStepper(self.component)
  let ds = st.dataSource
  if ds.isNil: return
  var indexToSelect = -1
  for i in 0 ..< ds.size():
    if itemText(ds.getItem(i)) == self.value.toString():
      indexToSelect = i
      break
  if indexToSelect != -1: st.selectedIndex = indexToSelect
  elif self.value.kind == vkInt: st.selectedIndex = self.value.toInt()

method incrementValue*(self: OptionStepper) {.base.} =
  let ds = self.dataSource
  if ds.isNil: return
  var n = self.selectedIndex + 1
  if n > ds.size() - 1: n = 0
  self.selectedIndex = n

method deincrementValue*(self: OptionStepper) {.base.} =
  let ds = self.dataSource
  if ds.isNil: return
  var n = self.selectedIndex - 1
  if n < 0: n = ds.size() - 1
  self.selectedIndex = n

# ------------------------------------------------------------------ layout
proc osBorder(self: OptionStepperLayout): float =
  if self.component.style.isNil: 0.0 else: self.component.style.borderSize.get(0.0)

method resizeChildren*(self: OptionStepperLayout) =
  let value = valueLabel(self.component)
  let deinc = findComponent[Button](self.component, "deinc")
  let inc = findComponent[Button](self.component, "inc")
  if value.isNil or deinc.isNil or inc.isNil: return
  let u = self.usableSize()
  deinc.height = u.height - (self.osBorder() * 2)
  value.width = u.width - (deinc.width() + inc.width())
  inc.height = u.height - (self.osBorder() * 2)

method repositionChildren*(self: OptionStepperLayout) =
  let value = valueLabel(self.component)
  let deinc = findComponent[Button](self.component, "deinc")
  let inc = findComponent[Button](self.component, "inc")
  if value.isNil or deinc.isNil or inc.isNil: return
  let b = self.osBorder()
  deinc.left = self.paddingLeft() + b
  deinc.top = self.paddingTop() + b
  value.left = deinc.left + deinc.width()
  value.top = self.paddingTop() + self.marginTop(value)
  inc.left = value.left + value.width() - b - b
  inc.top = self.paddingTop() + b

# ------------------------------------------------------------------ builder
method create*(self: OptionStepperBuilder) =
  let st = self.component
  let value = newLabel()
  value.id = "value"
  value.addClass("stepper-value")
  discard st.addComponent(value)
  let deinc = newButton()
  deinc.id = "deinc"
  deinc.addClass("stepper-deinc")
  deinc.allowFocus = false
  deinc.repeater = true
  discard st.addComponent(deinc)
  let inc = newButton()
  inc.id = "inc"
  inc.addClass("stepper-inc")
  inc.allowFocus = false
  inc.repeater = true
  discard st.addComponent(inc)

method applyStyle*(self: OptionStepperBuilder, style: Style) =
  let value = valueLabel(self.component)
  if value.isNil or style.isNil: return
  let cs = value.customStyle
  if cs.color != style.color or cs.fontName != style.fontName or cs.fontSize != style.fontSize or
     cs.cursor != style.cursor or cs.textAlign != style.textAlign:
    cs.color = style.color
    cs.fontName = style.fontName
    cs.fontSize = style.fontSize
    cs.cursor = style.cursor
    cs.textAlign = style.textAlign
    value.invalidateComponentStyle()

proc setupOptionStepper*(result: OptionStepper, typeNames: varargs[string]) =
  result.layoutFactory = proc(): Layout = OptionStepperLayout()
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder = OptionStepperBuilder(component: c)
  result.initInteractiveComponent()
  result.addTypeClasses(typeNames)
  result.behaviours.register("dataSource", proc(c: ComponentRoot): Behaviour =
    let b = OSDataSourceBehaviour(value: newVariant()); b.initBehaviour(c); b)
  result.behaviours.register("selectedIndex", proc(c: ComponentRoot): Behaviour =
    let b = OSSelectedIndexBehaviour(); b.initBehaviour(c); b, toVariant(0))
  result.behaviours.register("selectedItem", proc(c: ComponentRoot): Behaviour =
    let b = OSSelectedItemBehaviour(); b.initBehaviour(c); b)
  result.behaviours.applyDefaults()

  let st = result
  st.registerEvent(EventClick, proc(e: MouseEvent) = st.focus = true)
  st.registerEvent(EventMouseWheel, proc(e: MouseEvent) =
    if not st.focus():
      var p = st.parentComponent
      while not p.isNil:
        if p.hasClass("scrollview") or p.hasClass("ScrollView"): return
        p = p.parentComponent
    e.canceled = true
    st.focus = true
    if e.delta > 0: st.incrementValue() else: st.deincrementValue())
  findComponent[Button](st, "deinc").registerEvent(EventClick, proc(e: MouseEvent) =
    st.focus = true
    st.deincrementValue())
  findComponent[Button](st, "inc").registerEvent(EventClick, proc(e: MouseEvent) =
    st.focus = true
    st.incrementValue())

proc newOptionStepper*(): OptionStepper =
  result = OptionStepper()
  result.setupOptionStepper("OptionStepper", "InteractiveComponent")
