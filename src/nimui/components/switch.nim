## Binary state toggle switch component with sliding knob and status text.

import std/options
import ../core/component
export component
import ../core/interactive_component
import ../components/button
import ../components/label
import ../components/spacer
import ../geom/size as geomSize
import ../layouts/horizontal_layout
import ../layouts/default_layout
import ../layouts/layout as layoutMod
import ../util/variant
import ../events/ui_event
import ../events/mouse_event
import ../behaviours/behaviour
import ../behaviours/data_behaviour
export interactive_component
export default_layout
export data_behaviour

type
  SwitchButtonSub* = ref object of InteractiveComponent
    selectedState: bool
    posVal: float
    selectedTextVal, unselectedTextVal: string
    extra*: Component
    knob*: Button
    labelDisplay*: Label

  SwitchButtonLayout* = ref object of DefaultLayout

# --- forward declarations (auto) ---
method repositionChildren*(self: SwitchButtonLayout)
proc newSwitchButtonLayout*(): SwitchButtonLayout =
  SwitchButtonLayout()

method repositionChildren*(self: SwitchButtonLayout) =
  ## Haxe SwitchButtonLayout.repositionChildren (no super call: children are positioned manually)
  let sub = SwitchButtonSub(self.component)
  let button = sub.knob
  let label = sub.labelDisplay
  if button.isNil or label.isNil: return
  button.top = self.paddingTop()
  label.top = (sub.componentHeight() / 2.0) - (label.componentHeight() / 2.0)
  if sub.selectedState:
    label.left = (button.componentWidth() / 2.0) - (label.componentWidth() / 2.0)
  else:
    label.left = button.left + button.componentWidth() + (button.componentWidth() / 2.0) - (label.componentWidth() / 2.0)
  let ucx = self.usableWidth() - button.width()
  let x = (sub.posVal - 0.0) / (100.0 - 0.0) * ucx
  button.left = self.paddingLeft() + x
  if not sub.extra.isNil:
    sub.extra.top = (sub.height() / 2.0) - (sub.extra.height() / 2.0)

proc pos*(self: SwitchButtonSub): float {.inline.} = self.posVal
proc `pos=`*(self: SwitchButtonSub, v: float) =
  if self.posVal == v: return
  self.posVal = v
  self.invalidateComponentLayout()

proc selectedState*(self: SwitchButtonSub): bool {.inline.} = self.selectedState

proc `selected=`*(self: SwitchButtonSub, value: bool) =
  if value == self.selectedState: return
  self.invalidateComponentData()
  self.invalidateComponentLayout()
  self.selectedState = value
  if not value:
    self.labelDisplay.text = self.unselectedTextVal
    self.labelDisplay.removeClass(":selected")
    self.removeClass(":selected", true, true)
    self.addClass(":unselected", true, true)
  else:
    self.labelDisplay.text = self.selectedTextVal
    self.labelDisplay.addClass(":selected")
    self.removeClass(":unselected", true, true)
    self.addClass(":selected", true, true)
  self.dispatch(newUIEvent(EventChange))

proc selected*(self: SwitchButtonSub): bool {.inline.} = self.selectedState

proc `selectedText=`*(self: SwitchButtonSub, v: string) =
  self.selectedTextVal = v
  if self.isReady and self.selectedState: self.labelDisplay.text = v
proc `unselectedText=`*(self: SwitchButtonSub, v: string) =
  self.unselectedTextVal = v
  if self.isReady and not self.selectedState: self.labelDisplay.text = v

proc newSwitchButtonSub*(): SwitchButtonSub =
  result = SwitchButtonSub(selectedState: false)
  result.layoutFactory = proc(): Layout = newSwitchButtonLayout()
  result.initInteractiveComponent()
  result.addTypeClasses("SwitchButtonSub", "InteractiveComponent")

  result.extra = newComponent()
  result.extra.addClass("switch-button-sub-extra")
  discard result.addComponent(result.extra)

  result.labelDisplay = newLabel()
  result.labelDisplay.id = "switch-label"
  result.labelDisplay.addClass("switch-label")
  result.labelDisplay.text = ""
  discard result.addComponent(result.labelDisplay)

  result.knob = newButton()
  result.knob.id = "switch-button"
  result.knob.addClass("switch-button")
  result.knob.allowFocus = false
  discard result.addComponent(result.knob)

  let selfRef = result
  # CSS keyframes animate `pos` (and background-color) through these hooks (Actuator get/set by name)
  selfRef.animGet = proc(name: string): Option[float] =
    if name == "pos": some(selfRef.posVal) else: none(float)
  selfRef.animSet = proc(name: string, v: float): bool =
    if name == "pos": selfRef.pos = v; true else: false
  selfRef.registerEvent(EventClick, proc(e: MouseEvent) =
    selfRef.selected = not selfRef.selectedState
  )

type
  Switch* = ref object of InteractiveComponent
    buttonSub*: SwitchButtonSub

type
  SwitchSelectedBehaviour* = ref object of DataBehaviour

method validateData*(self: SwitchSelectedBehaviour) =
  ## Haxe: findComponent(SwitchButtonSub).selected = _value   (the sub dispatches CHANGE, Builder relays it)
  let sw = Switch(self.component)
  sw.buttonSub.selected = self.value.toBool()

proc selected*(self: Switch): bool {.inline.}
proc `selected=`*(self: Switch, val: bool) {.inline.}

type
  SwitchValueBehaviour* = ref object of Behaviour

method get*(self: SwitchValueBehaviour): Variant =
  toVariant(Switch(self.component).selected)

method set*(self: SwitchValueBehaviour, value: Variant) =
  Switch(self.component).selected = value.toBool()

type
  SwitchTextBehaviour* = ref object of DataBehaviour

method validateData*(self: SwitchTextBehaviour) =
  var lbl = findComponent[Label](self.component, "", recursive = false)
  if lbl.isNil:
    lbl = newLabel()
    lbl.styleNames = "switch-label"
    lbl.id = "switch-label"
    discard self.component.addComponentAt(lbl, 0)
    let spacer = newSpacer()          # Haxe: "TODO: ugly"
    spacer.percentWidth = 100.0
    discard self.component.addComponentAt(spacer, 1)
    self.component.invalidateComponentStyle(true)
  lbl.text = self.value.toString()

proc newSwitch*(selected: bool = false): Switch =
  result = Switch()
  result.layoutFactory = proc(): Layout = newHorizontalLayout()
  result.initInteractiveComponent()
  result.addTypeClasses("Switch", "InteractiveComponent")

  result.buttonSub = newSwitchButtonSub()
  discard result.addComponent(result.buttonSub)

  result.behaviours.register("value", proc(c: ComponentRoot): Behaviour =
    let b = SwitchValueBehaviour(); b.initBehaviour(c); b)
  result.behaviours.register("text", proc(c: ComponentRoot): Behaviour =
    let b = SwitchTextBehaviour(); b.initBehaviour(c); b)
  result.behaviours.register("selected", proc(c: ComponentRoot): Behaviour =
    let b = SwitchSelectedBehaviour(); b.initBehaviour(c); b
  , toVariant(selected))

  let selfRef = result
  selfRef.buttonSub.registerEvent(EventChange, proc(e: UIEvent) =
    selfRef.behaviours.softSet("selected", toVariant(selfRef.buttonSub.selectedState))
    selfRef.dispatch(newUIEvent(EventChange))
  )

proc selected*(self: Switch): bool {.inline.} =
  self.buttonSub.selectedState

proc `selected=`*(self: Switch, val: bool) {.inline.} =
  self.behaviours.set("selected", toVariant(val))
