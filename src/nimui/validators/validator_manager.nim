## Factory registry for named validator instances.

import std/tables
import ../util/variant
import ./i_validator
import ./required_validator
import ./number_validator
import ./number_range_validator
import ./email_validator
import ./pattern_validator

type
  ValidatorFactory* = proc(): IValidator {.closure.}

  ValidatorItem* = object
    factory*: ValidatorFactory
    defaultProperties*: Table[string, Variant]

  ValidatorManager* = ref object
    registry: Table[string, ValidatorItem]

var gValidatorManagerInstance: ValidatorManager = nil

proc instance*(): ValidatorManager =
  if gValidatorManagerInstance.isNil:
    gValidatorManagerInstance = ValidatorManager(registry: initTable[string, ValidatorItem]())
    # Register core defaults
    gValidatorManagerInstance.registry["required"] = ValidatorItem(factory: proc(): IValidator = newRequiredValidator())
    gValidatorManagerInstance.registry["number"] = ValidatorItem(factory: proc(): IValidator = newNumberValidator())
    gValidatorManagerInstance.registry["range"] = ValidatorItem(factory: proc(): IValidator = newNumberRangeValidator())
    gValidatorManagerInstance.registry["pattern"] = ValidatorItem(factory: proc(): IValidator = newPatternValidator())
    gValidatorManagerInstance.registry["email"] = ValidatorItem(factory: proc(): IValidator = newEmailValidator())
  gValidatorManagerInstance

proc registerValidator*(self: ValidatorManager, id: string, factory: ValidatorFactory, defaultProperties = initTable[string, Variant]()) =
  self.registry[id] = ValidatorItem(factory: factory, defaultProperties: defaultProperties)

proc createValidator*(self: ValidatorManager, id: string): IValidator =
  if self.registry.hasKey(id):
    let item = self.registry[id]
    result = item.factory()
    for k, v in item.defaultProperties:
      result.setProperty(k, v)
  else:
    result = nil
