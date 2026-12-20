## Group container coordinating option elements and managing initial reset values.

import std/tables
import ./box
import ../layouts/horizontal_layout
import ../layouts/layout as layoutMod
import ../components/option_box
import ../components/option_box_groups
import ../util/guid
import ../util/variant
import ../events/ui_event
import ../behaviours/behaviour
import ../behaviours/data_behaviour
export data_behaviour
export box

type
  Group* = ref object of Box
    componentGroupVal*: string
    initialValues: Table[Component, Variant]

proc newGroup*(): Group

type
  GroupSelectedOptionBehaviour* = ref object of DataBehaviour

# --- forward declarations (auto) ---
method get*(self: GroupSelectedOptionBehaviour): Variant
proc resetGroup*(self: Group)
proc componentGroup*(self: Group): string {.inline.}
proc `componentGroup=`*(self: Group, val: string)
method get*(self: GroupSelectedOptionBehaviour): Variant =
  let g = Group(self.component)
  for child in g.childComponents:
    if child of OptionBox and OptionBox(child).selected:
      return toVariant(child)
  newVariant()

proc resetGroup*(self: Group) =
  for comp, val in self.initialValues:
    comp.value = val

proc registerGroupBehaviours*(self: Group) =
  self.behaviours.register("selectedOption", proc(c: ComponentRoot): Behaviour =
    let b = GroupSelectedOptionBehaviour(); b.initBehaviour(c); b
  )

proc newGroup*(): Group =
  result = Group(
    componentGroupVal: "group_" & uuid(),
    initialValues: initTable[Component, Variant]()
  )
  result.layoutFactory = proc(): Layout = newHorizontalLayout()
  result.initComponent("Group", "Box")
  result.addTypeClasses("Group", "Box")
  Box(result).registerBoxBehaviours()
  result.registerGroupBehaviours()


proc componentGroup*(self: Group): string {.inline.} = self.componentGroupVal
proc `componentGroup=`*(self: Group, val: string) =
  self.componentGroupVal = val
  for child in self.childComponents:
    if child of OptionBox:
      OptionBox(child).componentGroup = val
