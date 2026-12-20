## Transforms scalar primitives into table/record representation.

import ../../util/variant

type
  NativeTypeTransformer* = ref object of RootObj

proc newNativeTypeTransformer*(): NativeTypeTransformer =
  NativeTypeTransformer()

proc transformFrom*(self: NativeTypeTransformer, item: Variant): Variant =
  case item.kind
  of vkString, vkInt, vkFloat, vkBool:
    toVariantSeq([item])
  else:
    item
