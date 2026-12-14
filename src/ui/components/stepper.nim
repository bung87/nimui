## Stepper control providing stacked or adjacent increment and decrement buttons.

import std/[options, math]
import ../core/component
export component
import ../core/interactive_component
import ../containers/box
import ../layouts/vertical_layout
import ../layouts/layout as layoutMod
import ../components/button
import ../util/variant
import ../util/math_util
import ../behaviours/behaviour
import ../behaviours/data_behaviour
import ../behaviours/default_behaviour
import ../events/ui_event
import ../events/mouse_event
export data_behaviour
export box

type
  Stepper* = ref object of Box
    posVal*: float
    stepVal*: float
    minVal*: Option[float]
    maxVal*: Option[float]
    precisionVal*: Option[int]
    repeater*: bool
    repeatInterval*: int

type
  StepperPosBehaviour* = ref object of DataBehaviour

# --- forward declarations (auto) ---
method validateData*(self: StepperPosBehaviour)
proc increment*(self: Stepper)
proc deincrement*(self: Stepper)
proc newStepper*(): Stepper

proc pos*(self: Stepper): float {.inline.}
proc `pos=`*(self: Stepper, val: float) {.inline.}
method validateData*(self: StepperPosBehaviour) =
  let st = Stepper(self.component)
  var v = self.value.toNumber()
  if st.minVal.isSome: v = max(st.minVal.get(), v)
  if st.maxVal.isSome: v = min(st.maxVal.get(), v)
  st.posVal = v
  self.component.dispatch(newUIEvent(EventChange))

proc increment*(self: Stepper) =
  var nextVal = self.posVal + self.stepVal
  if self.maxVal.isSome and nextVal > self.maxVal.get():
    nextVal = self.maxVal.get()
  if self.precisionVal.isSome:
    nextVal = round(nextVal, self.precisionVal.get())
  self.behaviours.set("pos", toVariant(nextVal))

proc deincrement*(self: Stepper) =
  var nextVal = self.posVal - self.stepVal
  if self.minVal.isSome and nextVal < self.minVal.get():
    nextVal = self.minVal.get()
  if self.precisionVal.isSome:
    nextVal = round(nextVal, self.precisionVal.get())
  self.behaviours.set("pos", toVariant(nextVal))

proc registerStepperBehaviours*(self: Stepper) =
  self.behaviours.register("pos", proc(c: ComponentRoot): Behaviour =
    let b = StepperPosBehaviour(); b.initBehaviour(c); b
  , toVariant(0.0))

proc newStepper*(): Stepper =
  result = Stepper(
    posVal: 0.0,
    stepVal: 1.0,
    minVal: none(float),
    maxVal: none(float),
    precisionVal: none(int),
    repeater: true,
    repeatInterval: 100
  )
  result.layoutFactory = proc(): Layout = newVerticalLayout()
  result.initComponent("Stepper", "VBox", "Box")
  result.addTypeClasses("Stepper", "VBox", "Box")
  Box(result).registerBoxBehaviours()
  result.registerStepperBehaviours()


  let incBtn = newButton()
  incBtn.id = "stepper-inc"
  incBtn.addClass("stepper-button")
  incBtn.addClass("stepper-inc")
  incBtn.repeater = true
  incBtn.easeInRepeater = true
  incBtn.allowFocus = false
  discard result.addComponent(incBtn)

  let deincBtn = newButton()
  deincBtn.id = "stepper-deinc"
  deincBtn.addClass("stepper-button")
  deincBtn.addClass("stepper-deinc")
  deincBtn.repeater = true
  deincBtn.easeInRepeater = true
  deincBtn.allowFocus = false
  discard result.addComponent(deincBtn)

  let selfRef = result
  incBtn.registerEvent(EventClick, proc(e: MouseEvent) = selfRef.increment())
  deincBtn.registerEvent(EventClick, proc(e: MouseEvent) = selfRef.deincrement())

proc pos*(self: Stepper): float {.inline.} = self.posVal
proc `pos=`*(self: Stepper, val: float) {.inline.} = self.behaviours.set("pos", toVariant(val))

proc min*(self: Stepper): Option[float] {.inline.} = self.minVal
proc max*(self: Stepper): Option[float] {.inline.} = self.maxVal
proc `min=`*(self: Stepper, v: Option[float]) =
  self.minVal = v; self.invalidateComponentData()
proc `max=`*(self: Stepper, v: Option[float]) =
  self.maxVal = v; self.invalidateComponentData()
proc `min=`*(self: Stepper, v: float) = self.min = some(v)
proc `max=`*(self: Stepper, v: float) = self.max = some(v)
proc step*(self: Stepper): float {.inline.} = self.stepVal
proc `step=`*(self: Stepper, v: float) = self.stepVal = v
