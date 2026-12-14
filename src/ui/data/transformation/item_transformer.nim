## Interface for transforming dynamic data items into typed structures.

type
  IItemTransformer*[T] = ref object of RootObj
    transformFrom*: proc(item: T): T {.closure.}
