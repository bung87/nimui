## Data entry form coordinating grid layouts, validation pipelines, and submission events.

import std/tables
import ../core/component
export component
import ../core/interactive_component
import ../containers/box
import ../layouts/vertical_grid_layout
import ../layouts/layout as layoutMod
import ../animation/animation_tools
import ../validators/validator
import ../validators/validators
import ../validators/i_validator
import ../events/ui_event
import ../events/validator_event
import ../events/event_type

type
  Form* = ref object of Box
    highlightInvalidFields*: bool
    invalidFields*: seq[InteractiveComponent]
    invalidFieldMessages*: Table[InteractiveComponent, seq[string]]

proc newForm*(columns: int = 2): Form

# --- forward declarations (auto) ---
proc validateFormData*(self: Form, onComplete: proc(valid: bool) {.closure.})
proc submit*(self: Form)
proc validateFormData*(self: Form, onComplete: proc(valid: bool) {.closure.}) =
  self.invalidFields.setLen(0)
  self.invalidFieldMessages.clear()

  self.walkComponents(proc(c: Component): bool =
    if c of InteractiveComponent:
      let ic = InteractiveComponent(c)
      if not ic.validatorsList.isNil and ic.validatorsList.len() > 0:
        if not ic.validatorsList.validate():
          self.invalidFields.add(ic)
          var msgs: seq[string] = @[]
          for v in ic.validatorsList:
            msgs.add(v.invalidMessage)
          self.invalidFieldMessages[ic] = msgs
    true
  )

  if self.invalidFields.len == 0:
    self.dispatch(newValidatorEvent(EventValidData))
    onComplete(true)
  else:
    if self.highlightInvalidFields:
      for f in self.invalidFields:
        discard shake(f)
        discard flash(f)
    self.dispatch(newValidatorEvent(EventInvalidData))
    onComplete(false)

proc columns*(self: Form): int =
  ## Haxe Form.columns getter: -1 when the layout is not a VerticalGridLayout
  if self.layout of VerticalGridLayout: VerticalGridLayout(self.layout).columns else: -1

proc `columns=`*(self: Form, value: int) =
  if self.layout.isNil:
    self.layout = newVerticalGridLayout(value)
  elif not (self.layout of VerticalGridLayout):
    self.layout = newVerticalGridLayout(value)
  VerticalGridLayout(self.layout).columns = value
  self.invalidateComponentLayout()

proc validateForm(self: Form, fn: proc(valid: bool)) =
  fn(true)   # extension hook, as in Haxe

proc submit*(self: Form) =
  ## Haxe: dispatches a bubbling SUBMIT; the FormEvents listener validates and cancels.
  self.dispatch(newUIEvent(EventSubmit, bubble = true))

proc onFormSubmit(self: Form, event: UIEvent) =
  ## port of FormEvents.onSubmit
  self.dispatch(newUIEvent(EventSubmitStart, bubble = true))
  self.validateFormData(proc(valid: bool) =
    if not valid: event.canceled = true
    else:
      self.validateForm(proc(v: bool) =
        if not v: event.canceled = true))

proc makeSubmitHandler(self: Form): proc(e: UIEvent) =
  result = proc(e: UIEvent) = onFormSubmit(self, e)

proc newForm*(columns: int = 2): Form =
  result = Form(
    highlightInvalidFields: true,
    invalidFields: @[],
    invalidFieldMessages: initTable[InteractiveComponent, seq[string]]()
  )
  result.layoutFactory = proc(): Layout = newVerticalGridLayout(columns)
  result.initComponent("Form", "Box")
  result.addTypeClasses("Form", "Box")
  Box(result).registerBoxBehaviours()
  result.registerEvent(EventSubmit, makeSubmitHandler(result))
