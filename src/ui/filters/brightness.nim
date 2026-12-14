import ../util/variant
import ./filter
export filter

type
  Brightness* = ref object of Filter
    multiplier*: float

proc newBrightness*(multiplier: float = 1.0): Brightness =
  Brightness(multiplier: multiplier)

method parse*(self: Brightness, details: seq[Variant]) =
  let defs = @[toVariant(1.0)]
  let p = applyDefaults(details, defs)
  self.multiplier = max(0.0, p[0].toNumber())
