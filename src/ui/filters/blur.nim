## Gaussian blur visual filter.

import ../util/variant
import ./filter
export filter

type
  Blur* = ref object of Filter
    amount*: float

proc newBlur*(amount: float = 1.0): Blur =
  Blur(amount: amount)

method parse*(self: Blur, details: seq[Variant]) =
  let defs = @[toVariant(1.0)]
  let parsed = applyDefaults(details, defs)
  self.amount = parsed[0].toNumber()
