## Menu item with an option box (port of haxe.ui.containers.menus.MenuOptionBox).

import std/options
import ../../core/component
export component
import ../../core/composite_builder
import ../../components/option_box
import ../../components/label
import ../../layouts/layout as layoutMod
import ../../events/ui_event
import ../../events/mouse_event
import ../../util/variant
import ../../behaviours/behaviour
import ../../behaviours/data_behaviour
import ./menu_item
export menu_item

type
  MenuOptionBox* = ref object of MenuItem
    optionBox*: OptionBox

  MenuOptionBoxBuilder* = ref object of CompositeBuilder
  MOTextBehaviour* = ref object of DataBehaviour
  MOSelectedBehaviour* = ref object of DataBehaviour
  MOGroupBehaviour* = ref object of DataBehaviour

proc obOf(c: Component): OptionBox = findComponent[OptionBox](c, "", false)

method validateData*(self: MOTextBehaviour) =
  let ob = obOf(self.component)
  if not ob.isNil: ob.text = self.value.toString()

method validateData*(self: MOSelectedBehaviour) =
  let ob = obOf(self.component)
  if not ob.isNil: ob.selected = self.value.toBool()

method get*(self: MOSelectedBehaviour): Variant =
  let ob = obOf(self.component)
  if ob.isNil: toVariant(false) else: toVariant(ob.selected)

method validateData*(self: MOGroupBehaviour) =
  let ob = obOf(self.component)
  if not ob.isNil: ob.componentGroup = self.value.toString()

method create*(self: MenuOptionBoxBuilder) =
  let mc = MenuOptionBox(self.component)
  mc.optionBox = newOptionBox()
  mc.optionBox.addClass("menuitem-optionbox")
  mc.optionBox.percentWidth = some(100.0)
  let comp = self.component
  mc.optionBox.registerEvent(EventChange, proc(e: UIEvent) = comp.dispatch(e))
  discard comp.addComponent(mc.optionBox)
  let label = newLabel()
  label.id = "menuitem-shortcut-label"
  label.addClass("menuitem-shortcut-label")
  discard comp.addComponent(label)

proc selected*(self: MenuOptionBox): bool = self.optionBox.selected
proc `selected=`*(self: MenuOptionBox, val: bool) = self.behaviours.set("selected", toVariant(val))

proc newMenuOptionBox*(text: string = "", selected: bool = false): MenuOptionBox =
  result = MenuOptionBox()
  result.layoutFactory = proc(): Layout = newMenuItemLayout()
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder = MenuOptionBoxBuilder(component: c)
  result.initComponent("MenuOptionBox", "MenuItem", "Box")
  result.addTypeClasses("MenuOptionBox", "MenuItem", "Box")
  result.registerMenuItemExtras()
  result.registerMenuItemHover()
  result.behaviours.register("text", proc(c: ComponentRoot): Behaviour =
    let b = MOTextBehaviour(); b.initBehaviour(c); b)
  result.behaviours.register("selected", proc(c: ComponentRoot): Behaviour =
    let b = MOSelectedBehaviour(); b.initBehaviour(c); b)
  result.behaviours.register("componentGroup", proc(c: ComponentRoot): Behaviour =
    let b = MOGroupBehaviour(); b.initBehaviour(c); b)
  let selfRef = result
  selfRef.registerEvent(EventClick, proc(e: MouseEvent) =
    if selfRef.optionBox.hitTest(e.screenX, e.screenY): return
    selfRef.optionBox.selected = not selfRef.optionBox.selected)
  if text.len > 0: result.behaviours.set("text", toVariant(text))
  if selected: result.behaviours.set("selected", toVariant(true))
