## Input data validation results events.

import ./ui_event
import ./event_type
import ../util/variant
export ui_event

type
  IValidator* = ref object of RootObj
    validate*: proc(value: Variant): bool {.closure.}

  ValidatorEvent* = ref object of UIEvent
    validator*: IValidator
    valid*: bool

proc newValidatorEvent*(eventType: EventType[ValidatorEvent]): ValidatorEvent =
  ValidatorEvent(`type`: string(eventType))

method clone*(self: ValidatorEvent): UIEvent =
  let c = newValidatorEvent(eventType[ValidatorEvent](self.`type`))
  c.validator = self.validator
  c.valid = self.valid
  c.targetRef = self.targetRef
  c

let
  EventValidData*   = eventType[ValidatorEvent]("validdata")
  EventInvalidData* = eventType[ValidatorEvent]("invaliddata")
