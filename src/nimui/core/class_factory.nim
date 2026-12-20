## Generic factory creating typed component instances and applying dynamic properties.

import std/tables
import ../util/variant

type
  ClassFactory*[T] = ref object
    generator*: proc(): T {.closure.}
    properties*: Table[string, Variant]

proc newClassFactory*[T](generator: proc(): T {.closure.}, properties = initTable[string, Variant]()): ClassFactory[T] =
  ClassFactory[T](generator: generator, properties: properties)

proc newInstance*[T](self: ClassFactory[T]): T =
  result = self.generator()
