## OptionBox (radio button) component participating in mutual exclusion groups.

import ../core/component
export component
import ../util/variant
import ./check_box
import ../layouts/horizontal_layout
import ../events/mouse_event
import ./option_box_groups
import ../behaviours/behaviour
import ../behaviours/data_behaviour
export data_behaviour
export check_box

type
  OptionBox* = ref object of CheckBox
    componentGroup*: string

type
  OptionBoxSelectedBehaviour* = ref object of CheckBoxSelectedBehaviour

# --- forward declarations (auto) ---
type
  OptionBoxGroupBehaviour* = ref object of DefaultBehaviour

method set*(self: OptionBoxGroupBehaviour, value: Variant) =
  ## joining a group registers the box so selections become mutually exclusive
  procCall self.DefaultBehaviour.set(value)
  option_box_groups.instance().add(value.toString(), self.component)

method validateData*(self: OptionBoxSelectedBehaviour)
method validateData*(self: OptionBoxSelectedBehaviour) =
  procCall self.CheckBoxSelectedBehaviour.validateData()
  option_box_groups.instance().setSelection(self.component, self.value.toBool())

proc newOptionBox*(text: string = "", group: string = "defaultGroup", selected: bool = false): OptionBox =
  result = OptionBox(componentGroup: group)
  result.layoutFactory = proc(): Layout = newHorizontalLayout()
  result.initInteractiveComponent()
  result.addTypeClasses("OptionBox", "CheckBox", "InteractiveComponent")
  result.registerCheckBoxBehaviours()
  let selfRef = result
  selfRef.registerEvent(EventClick, proc(e: MouseEvent) =
    selfRef.behaviours.set("selected", toVariant(true))
  )

  let valBox = newCheckBoxValue()
  valBox.addClass("optionbox-value")
  discard result.addComponent(valBox)

  result.registerToggleValue()
  result.behaviours.register("selected", proc(c: ComponentRoot): Behaviour =
    let b = OptionBoxSelectedBehaviour()
    b.initBehaviour(c)
    b
  )
  result.behaviours.register("componentGroup", proc(c: ComponentRoot): Behaviour =
    let b = OptionBoxGroupBehaviour()
    b.initBehaviour(c)
    b
  , toVariant(group))

  option_box_groups.instance().add(group, result)

  if text.len > 0: result.text = text
  result.selected = selected
