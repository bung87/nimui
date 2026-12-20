## Global dictionary for dynamically looked up style values.

import std/tables
import ../util/variant

type
  StyleLookupMap* = ref object
    valueMap: Table[string, Variant]

var gStyleLookupMapInstance: StyleLookupMap = nil

proc instance*(): StyleLookupMap =
  if gStyleLookupMapInstance.isNil:
    gStyleLookupMapInstance = StyleLookupMap(valueMap: initTable[string, Variant]())
  gStyleLookupMapInstance

proc set*(self: StyleLookupMap, name: string, value: Variant) {.inline.} =
  self.valueMap[name] = value

proc get*(self: StyleLookupMap, name: string): Variant {.inline.} =
  self.valueMap.getOrDefault(name, newVariant())

proc remove*(self: StyleLookupMap, name: string) {.inline.} =
  self.valueMap.del(name)
