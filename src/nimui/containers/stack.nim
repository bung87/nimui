## Stack container presenting a single child component at a time by index or identifier.

import std/options
import ./box
import ../core/composite_builder
import ../behaviours/behaviour
import ../behaviours/data_behaviour
import ../util/variant
import ../events/ui_event
export data_behaviour
export box

type
  Stack* = ref object of Box
    selectedIndexVal*: int
    selectedIdVal*: string

  StackBuilder* = ref object of CompositeBuilder
    currentPage*: Component

proc newStack*(): Stack

# Behaviours
type
  StackSelectedIndexBehaviour* = ref object of DataBehaviour

# --- forward declarations (auto) ---
method validateData*(self: StackSelectedIndexBehaviour)
proc prevPage*(self: Stack)
proc nextPage*(self: Stack)
method onComponentAdded*(self: StackBuilder, child: Component)
proc selectedIndex*(self: Stack): int {.inline.}
proc `selectedIndex=`*(self: Stack, idx: int) {.inline.}
proc selectedId*(self: Stack): string {.inline.}
proc `selectedId=`*(self: Stack, id: string) {.inline.}
method validateData*(self: StackSelectedIndexBehaviour) =
  let st = Stack(self.component)
  let idx = self.value.toInt()
  if idx < 0 or idx >= st.childComponents.len: return

  for i, child in st.childComponents:
    if i == idx:
      child.show()
      StackBuilder(st.compositeBuilder).currentPage = child
    else:
      child.hide()

  st.selectedIndexVal = idx
  st.dispatch(newUIEvent(EventChange))

type
  StackSelectedIdBehaviour* = ref object of DataBehaviour

method validateData*(self: StackSelectedIdBehaviour) =
  let st = Stack(self.component)
  let targetId = self.value.toString()
  for i, child in st.childComponents:
    if child.id == targetId:
      st.behaviours.set("selectedIndex", toVariant(i))
      break

proc prevPage*(self: Stack) =
  if self.childComponents.len == 0: return
  var nextIdx = self.selectedIndexVal - 1
  if nextIdx < 0: nextIdx = self.childComponents.len - 1
  self.behaviours.set("selectedIndex", toVariant(nextIdx))

proc nextPage*(self: Stack) =
  if self.childComponents.len == 0: return
  var nextIdx = self.selectedIndexVal + 1
  if nextIdx >= self.childComponents.len: nextIdx = 0
  self.behaviours.set("selectedIndex", toVariant(nextIdx))

proc newStackBuilder*(st: Stack): StackBuilder =
  StackBuilder(component: st, currentPage: nil)

method onComponentAdded*(self: StackBuilder, child: Component) =
  let st = Stack(self.component)
  if st.selectedIndexVal < 0:
    st.selectedIndexVal = 0

  let idx = st.childComponents.find(child)
  if idx == st.selectedIndexVal:
    child.show()
    self.currentPage = child
  else:
    child.hide()

proc registerStackBehaviours*(self: Stack) =
  self.behaviours.register("selectedIndex", proc(c: ComponentRoot): Behaviour =
    let b = StackSelectedIndexBehaviour(); b.initBehaviour(c); b
  , toVariant(-1))
  self.behaviours.register("selectedId", proc(c: ComponentRoot): Behaviour =
    let b = StackSelectedIdBehaviour(); b.initBehaviour(c); b
  )

proc newStack*(): Stack =
  result = Stack(
    selectedIndexVal: -1,
    selectedIdVal: ""
  )
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder = newStackBuilder(Stack(c))
  result.initComponent("Stack", "Box")
  result.addTypeClasses("Stack", "Box")
  Box(result).registerBoxBehaviours()
  result.registerStackBehaviours()


proc selectedIndex*(self: Stack): int {.inline.} = self.selectedIndexVal
proc `selectedIndex=`*(self: Stack, idx: int) {.inline.} =
  self.behaviours.set("selectedIndex", toVariant(idx))

proc selectedId*(self: Stack): string {.inline.} = self.selectedIdVal
proc `selectedId=`*(self: Stack, id: string) {.inline.} =
  self.behaviours.set("selectedId", toVariant(id))
