## Reflection query resolving property type signatures for components.

import std/options
import ../util/rtti

proc getTypeInfo*(className, property: string): string =
  let prop = getClassProperty(className, property)
  if prop.isSome: prop.get().propertyType else: ""
