## Remaps data object keys to conform to expected component column mappings.

import std/tables
import ../../util/variant

type
  FieldNameTransformer* = ref object of RootObj
    mapping*: Table[string, string]

proc newFieldNameTransformer*(mapping = initTable[string, string]()): FieldNameTransformer =
  FieldNameTransformer(mapping: mapping)

proc transformFrom*(self: FieldNameTransformer, item: Variant): Variant =
  item
