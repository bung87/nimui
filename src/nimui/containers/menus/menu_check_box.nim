## Menu item with a check box (port of haxe.ui.containers.menus.MenuCheckBox).

import std/options
import ../../core/component
export component
import ../../core/composite_builder
import ../../components/check_box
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
  MenuCheckBox* = ref object of MenuItem
    checkBox*: CheckBox

  MenuCheckBoxBuilder* = ref object of CompositeBuilder
  MCTextBehaviour* = ref object of DataBehaviour
  MCSelectedBehaviour* = ref object of DataBehaviour

proc cbOf(c: Component): CheckBox = findComponent[CheckBox](c, "", false)

method validateData*(self: MCTextBehaviour) =
  let cb = cbOf(self.component)
  if not cb.isNil: cb.text = self.value.toString()

method validateData*(self: MCSelectedBehaviour) =
  let cb = cbOf(self.component)
  if not cb.isNil: cb.selected = self.value.toBool()

method get*(self: MCSelectedBehaviour): Variant =
  let cb = cbOf(self.component)
  if cb.isNil: toVariant(false) else: toVariant(cb.selected)

method create*(self: MenuCheckBoxBuilder) =
  let mc = MenuCheckBox(self.component)
  mc.checkBox = newCheckBox()
  mc.checkBox.addClass("menuitem-checkbox")
  mc.checkBox.percentWidth = some(100.0)
  let comp = self.component
  mc.checkBox.registerEvent(EventChange, proc(e: UIEvent) = comp.dispatch(e))
  discard comp.addComponent(mc.checkBox)
  let label = newLabel()
  label.id = "menuitem-shortcut-label"
  label.addClass("menuitem-shortcut-label")
  discard comp.addComponent(label)

proc selected*(self: MenuCheckBox): bool = self.checkBox.selected
proc `selected=`*(self: MenuCheckBox, val: bool) = self.behaviours.set("selected", toVariant(val))

proc newMenuCheckBox*(text: string = "", selected: bool = false): MenuCheckBox =
  result = MenuCheckBox()
  result.layoutFactory = proc(): Layout = newMenuItemLayout()
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder = MenuCheckBoxBuilder(component: c)
  result.initComponent("MenuCheckBox", "MenuItem", "Box")
  result.addTypeClasses("MenuCheckBox", "MenuItem", "Box")
  result.registerMenuItemExtras()
  result.registerMenuItemHover()
  result.behaviours.register("text", proc(c: ComponentRoot): Behaviour =
    let b = MCTextBehaviour(); b.initBehaviour(c); b)
  result.behaviours.register("selected", proc(c: ComponentRoot): Behaviour =
    let b = MCSelectedBehaviour(); b.initBehaviour(c); b)
  let selfRef = result
  selfRef.registerEvent(EventClick, proc(e: MouseEvent) =
    if selfRef.checkBox.hitTest(e.screenX, e.screenY): return
    selfRef.checkBox.selected = not selfRef.checkBox.selected)
  if text.len > 0: result.behaviours.set("text", toVariant(text))
  if selected: result.behaviours.set("selected", toVariant(true))
