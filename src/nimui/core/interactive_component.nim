## Base class for interactive components capable of keyboard focus, mouse hover, and validation.

import ../core/component
export component
import ../core/interfaces
import ../events/ui_event
import ../events/focus_event
import ../focus/focus_manager
import ../validators/validators
import ../util/variant

type
  InteractiveComponent* = ref object of Component
    actionRepeatInterval*: int
    allowInteraction*: bool
    hasFocus: bool
    isAllowFocus: bool
    isAutoFocus: bool
    validatorsList*: Validators

proc initInteractiveComponent*(self: InteractiveComponent) =
  self.initComponent()
  self.actionRepeatInterval = 100
  self.allowInteraction = true
  self.hasFocus = false
  self.isAllowFocus = true
  self.isAutoFocus = true
  self.validatorsList = nil

proc newInteractiveComponent*(): InteractiveComponent =
  result = InteractiveComponent()
  result.initInteractiveComponent()
  result.addTypeClasses("InteractiveComponent")

proc focus*(self: InteractiveComponent): bool {.inline.} =
  self.hasFocus

proc `focus=`*(self: InteractiveComponent, value: bool) =
  if self.hasFocus == value or not self.isAllowFocus:
    return

  self.hasFocus = value
  if self.hasFocus:
    focus_manager.instance().focus = self
    self.dispatch(newFocusEvent(EventFocusIn))
  else:
    if focus_manager.instance().focus == self:
      focus_manager.instance().focus = nil
    self.dispatch(newFocusEvent(EventFocusOut))

  self.invalidateComponentData()

focus_manager.onUnfocus = proc(c: Component) =
  if c of InteractiveComponent: InteractiveComponent(c).focus = false

proc allowFocus*(self: InteractiveComponent): bool {.inline.} =
  self.isAllowFocus

proc `allowFocus=`*(self: InteractiveComponent, value: bool) =
  if self.isAllowFocus == value: return
  self.isAllowFocus = value
  for child in self.childComponents:
    if child of InteractiveComponent:
      InteractiveComponent(child).allowFocus = value

proc autoFocus*(self: InteractiveComponent): bool {.inline.} =
  self.isAutoFocus

proc `autoFocus=`*(self: InteractiveComponent, value: bool) =
  if self.isAutoFocus == value: return
  self.isAutoFocus = value
  for child in self.childComponents:
    if child of InteractiveComponent:
      InteractiveComponent(child).autoFocus = value

proc validators*(self: InteractiveComponent): Validators {.inline.} =
  self.validatorsList

proc `validators=`*(self: InteractiveComponent, val: Validators) =
  self.validatorsList = val
  if not self.validatorsList.isNil:
    self.validatorsList.component = self
    self.validatorsList.setup()
    discard self.validatorsList.validate()
    self.registerEvent(EventChange, proc(e: UIEvent) =
      if not self.validatorsList.isNil:
        discard self.validatorsList.validate()
    )
