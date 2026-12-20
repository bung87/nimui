import ../util/variant
import ./filter
export filter

type
  Grayscale* = ref object of Filter
    amount*: float

proc newGrayscale*(amount: float = 100.0): Grayscale =
  Grayscale(amount: amount)

method parse*(self: Grayscale, details: seq[Variant]) =
  let defs = @[toVariant(100.0)]
  let p = applyDefaults(details, defs)
  self.amount = p[0].toNumber()
