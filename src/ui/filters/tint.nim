import ../util/variant
import ./filter
export filter

type
  Tint* = ref object of Filter
    color*: int
    amount*: float

proc newTint*(color: int = 0, amount: float = 1.0): Tint =
  Tint(color: color, amount: amount)

method parse*(self: Tint, details: seq[Variant]) =
  let defs = @[toVariant(0), toVariant(1.0)]
  let p = applyDefaults(details, defs)
  self.color = p[0].toInt()
  self.amount = clamp(p[1].toNumber(), 0.0, 1.0)
