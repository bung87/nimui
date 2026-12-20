import ../util/variant
import ./filter
export filter

type
  Invert* = ref object of Filter
    multiplier*: float

proc newInvert*(multiplier: float = 1.0): Invert =
  Invert(multiplier: multiplier)

method parse*(self: Invert, details: seq[Variant]) =
  let defs = @[toVariant(1.0)]
  let p = applyDefaults(details, defs)
  self.multiplier = max(0.0, p[0].toNumber())
