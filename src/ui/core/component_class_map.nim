## Registry mapping XML tags and shorthand aliases to component type identifiers.

import std/[strutils, tables]

type
  ComponentClassMap* = ref object
    map: Table[string, string]

var gClassMapInstance: ComponentClassMap = nil

proc instance*(): ComponentClassMap =
  if gClassMapInstance.isNil:
    gClassMapInstance = ComponentClassMap(map: initTable[string, string]())
  gClassMapInstance

proc register*(alias, className: string) =
  let clean = alias.replace("-", "").toLowerAscii()
  instance().map[clean] = className

proc get*(alias: string): string =
  let clean = alias.replace("-", "").toLowerAscii()
  instance().map.getOrDefault(clean, "")

proc hasClass*(className: string): bool =
  for _, v in instance().map:
    if v == className: return true
  false

proc list*(): seq[string] =
  result = @[]
  for k in instance().map.keys():
    result.add(k)

proc clear*() =
  instance().map.clear()
