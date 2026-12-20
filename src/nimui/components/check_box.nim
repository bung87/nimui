## Checkbox component displaying a binary state toggle box and text label.

import std/options
import ../core/component
export component
import ../core/interactive_component
import ../components/label
import ../components/image
import ../layouts/horizontal_layout
import ../behaviours/behaviour
import ../behaviours/data_behaviour
import ../events/ui_event
import ../events/mouse_event
import ../styles/style
import ../util/variant
export interactive_component
export data_behaviour

type
  CheckBoxValue* = ref object of InteractiveComponent

proc newCheckBoxValue*(): CheckBoxValue =
  result = CheckBoxValue()
  result.initInteractiveComponent()
  result.addTypeClasses("CheckBoxValue", "InteractiveComponent")
  result.addClass("checkbox-value")

proc createIcon*(self: CheckBoxValue) =
  ## the check mark / radio dot image, named after the parent (checkbox-icon, optionbox-icon)
  var icon = findComponent[Image](self, "")
  if icon.isNil and not self.parentComponent.isNil:
    icon = newImage()
    icon.id = self.parentComponent.nodeName & "-icon"
    icon.addClass(self.parentComponent.nodeName & "-icon")
    if not self.style.isNil and not self.style.icon.isNull:
      icon.behaviours.set("resource", self.style.icon)
    discard self.addComponent(icon)

method onReady*(self: CheckBoxValue) =
  self.createIcon()

method applyStyle*(self: CheckBoxValue, style: Style) =
  procCall self.Component.applyStyle(style)
  let icon = findComponent[Image](self, "")
  if not icon.isNil and not style.isNil:
    icon.behaviours.set("resource", style.icon)

type
  CheckBox* = ref object of InteractiveComponent

proc newCheckBox*(text: string = "", selected: bool = false): CheckBox

type
  CheckBoxSelectedBehaviour* = ref object of DataBehaviour

method validateData*(self: CheckBoxSelectedBehaviour) =
  let valComp = findComponent[CheckBoxValue](self.component, "")
  if not valComp.isNil:
    if self.value.toBool(): valComp.addClass(":selected")
    else: valComp.removeClass(":selected")
  self.component.dispatch(newUIEvent(EventChange))

type
  CheckBoxTextBehaviour* = ref object of DataBehaviour

method validateData*(self: CheckBoxTextBehaviour) =
  var lbl = findComponent[Label](self.component, "")
  if lbl.isNil:
    lbl = newLabel()
    lbl.id = "checkbox-label"
    lbl.addClass("checkbox-label")
    discard self.component.addComponent(lbl)
  lbl.text = self.value.toString()

proc selected*(self: CheckBox): bool {.inline.}
proc `selected=`*(self: CheckBox, val: bool)

type
  CheckBoxValueBehaviour* = ref object of Behaviour
    ## Haxe: a CheckBox's `value` is its selected state

method get*(self: CheckBoxValueBehaviour): Variant =
  toVariant(CheckBox(self.component).selected)

method set*(self: CheckBoxValueBehaviour, value: Variant) =
  CheckBox(self.component).selected = value.toBool()

proc registerToggleValue*(self: CheckBox) =
  self.behaviours.register("value", proc(c: ComponentRoot): Behaviour =
    let b = CheckBoxValueBehaviour(); b.initBehaviour(c); b)

proc registerCheckBoxBehaviours*(self: CheckBox) =
  self.registerToggleValue()
  self.behaviours.register("selected", proc(c: ComponentRoot): Behaviour =
    let b = CheckBoxSelectedBehaviour()
    b.initBehaviour(c)
    b
  )
  self.behaviours.register("text", proc(c: ComponentRoot): Behaviour =
    let b = CheckBoxTextBehaviour()
    b.initBehaviour(c)
    b
  )

proc newCheckBox*(text: string = "", selected: bool = false): CheckBox =
  result = CheckBox()
  result.layoutFactory = proc(): Layout = newHorizontalLayout()
  result.initInteractiveComponent()
  result.addTypeClasses("CheckBox", "InteractiveComponent")

  let valBox = newCheckBoxValue()
  discard result.addComponent(valBox)

  result.registerCheckBoxBehaviours()

  let selfRef = result
  selfRef.registerEvent(EventClick, proc(e: MouseEvent) =
    selfRef.behaviours.set("selected", toVariant(not selfRef.behaviours.get("selected").toBool()))
  )

  if text.len > 0: result.behaviours.set("text", toVariant(text))
  result.behaviours.set("selected", toVariant(selected))

proc selected*(self: CheckBox): bool {.inline.} =
  self.behaviours.get("selected").toBool()

proc `selected=`*(self: CheckBox, val: bool) =
  self.behaviours.set("selected", toVariant(val))
