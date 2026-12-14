## Graphical filter base class.

import ../util/variant

type
  Filter* = ref object of RootObj

method parse*(self: Filter, details: seq[Variant]) {.base.} =
  discard

proc applyDefaults*(params: seq[Variant], defaults: seq[Variant]): seq[Variant] =
  result = defaults
  for i in 0 ..< min(params.len, result.len):
    result[i] = params[i]
