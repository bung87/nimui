## Validation hierarchy layout cycle events.

import ./ui_event
import ./event_type
export ui_event

type
  ValidationEvent* = ref object of UIEvent

proc newValidationEvent*(eventType: string): ValidationEvent =
  ValidationEvent(`type`: eventType)

method clone*(self: ValidationEvent): UIEvent =
  let c = newValidationEvent(self.`type`)
  c.targetRef = self.targetRef
  c

let
  EventValidationStart* = eventType[ValidationEvent]("validationstart")
  EventValidationStop*  = eventType[ValidationEvent]("validationstop")
