import ../util/variant
import ./filter
export filter

type
  Saturate* = ref object of Filter
    multiplier*: float

proc newSaturate*(multiplier: float = 1.0): Saturate =
  Saturate(multiplier: multiplier)

method parse*(self: Saturate, details: seq[Variant]) =
  let defs = @[toVariant(1.0)]
  let p = applyDefaults(details, defs)
  self.multiplier = max(0.0, p[0].toNumber())
