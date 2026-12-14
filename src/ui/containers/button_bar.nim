## Linked button bar container ensuring uniform button sizing and single selection state.

import ./box
import ../components/button
import ../core/composite_builder
import ../behaviours/behaviour
import ../behaviours/data_behaviour
import ../util/variant
import ../events/ui_event
import ../events/mouse_event
export data_behaviour
export box

type
  ButtonBar* = ref object of Box
    toggleVal*: bool
    allowUnselectionVal*: bool
    selectedIndexVal*: int

  ButtonBarBuilder* = ref object of CompositeBuilder

type
  ButtonBarSelectedIndexBehaviour* = ref object of DataBehaviour

# --- forward declarations (auto) ---
method validateData*(self: ButtonBarSelectedIndexBehaviour)
method onComponentAdded*(self: ButtonBarBuilder, child: Component)
proc newButtonBar*(): ButtonBar

proc selectedIndex*(self: ButtonBar): int {.inline.}
proc `selectedIndex=`*(self: ButtonBar, val: int) {.inline.}
proc toggle*(self: ButtonBar): bool {.inline.}
proc `toggle=`*(self: ButtonBar, val: bool)
proc allowUnselection*(self: ButtonBar): bool {.inline.}
proc `allowUnselection=`*(self: ButtonBar, val: bool) {.inline.}
method validateData*(self: ButtonBarSelectedIndexBehaviour) =
  let bar = ButtonBar(self.component)
  let idx = self.value.toInt()
  bar.selectedIndexVal = idx

  let buttons = findComponents[Button](bar, "", maxDepth = 1)
  for i, btn in buttons:
    btn.selected = (i == idx)
  bar.dispatch(newUIEvent(EventChange))

proc newButtonBarBuilder*(bar: ButtonBar): ButtonBarBuilder =
  ButtonBarBuilder(component: bar)

method onComponentAdded*(self: ButtonBarBuilder, child: Component) =
  if child of Button:
    let btn = Button(child)
    btn.toggle = ButtonBar(self.component).toggleVal
    btn.registerEvent(EventClick, proc(e: MouseEvent) =
      let bar = ButtonBar(self.component)
      let btns = findComponents[Button](bar, "", maxDepth = 1)
      let clickIdx = btns.find(btn)
      if clickIdx == bar.selectedIndexVal and bar.allowUnselectionVal:
        bar.selectedIndex = -1
      else:
        bar.selectedIndex = clickIdx
    )

proc registerButtonBarBehaviours*(self: ButtonBar) =
  self.behaviours.register("selectedIndex", proc(c: ComponentRoot): Behaviour =
    let b = ButtonBarSelectedIndexBehaviour(); b.initBehaviour(c); b
  , toVariant(-1))

proc newButtonBar*(): ButtonBar =
  result = ButtonBar(
    toggleVal: true,
    allowUnselectionVal: false,
    selectedIndexVal: -1
  )
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder = newButtonBarBuilder(ButtonBar(c))
  result.initComponent("ButtonBar", "Box")
  result.addTypeClasses("ButtonBar", "Box")
  Box(result).registerBoxBehaviours()
  result.registerButtonBarBehaviours()


proc selectedIndex*(self: ButtonBar): int {.inline.} = self.selectedIndexVal
proc `selectedIndex=`*(self: ButtonBar, val: int) {.inline.} =
  self.behaviours.set("selectedIndex", toVariant(val))

proc toggle*(self: ButtonBar): bool {.inline.} = self.toggleVal
proc `toggle=`*(self: ButtonBar, val: bool) =
  self.toggleVal = val
  for btn in findComponents[Button](self, "", maxDepth = 1):
    btn.toggle = val

proc allowUnselection*(self: ButtonBar): bool {.inline.} = self.allowUnselectionVal
proc `allowUnselection=`*(self: ButtonBar, val: bool) {.inline.} = self.allowUnselectionVal = val
