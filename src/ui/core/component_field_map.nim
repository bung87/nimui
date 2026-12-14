## Property alias translation mapping declarative attributes to component identifiers.

import std/tables

const FieldMappings*: array[2, tuple[alias, actual: string]] = [
  ("group", "componentGroup"),
  ("contentLayout", "contentLayoutName")
]

proc mapField*(name: string): string =
  for pair in FieldMappings:
    if pair.alias == name:
      return pair.actual
  name
