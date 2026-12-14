## Contract defining input validation semantics and error message reporting.

import std/options
import ../core/component_base
import ../util/variant

type
  IValidator* = ref object of RootObj
    invalidMessage*: string

method setup*(self: IValidator, component: Component) {.base.} =
  discard

method validate*(self: IValidator, component: Component): Option[bool] {.base.} =
  none(bool)

method setProperty*(self: IValidator, name: string, value: Variant) {.base.} =
  discard
