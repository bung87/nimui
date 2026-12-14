import ../util/variant
import ./filter
export filter

type
  Outline* = ref object of Filter
    color*: int
    size*: int

proc newOutline*(color: int = 0, size: int = 1): Outline =
  Outline(color: color, size: size)

method parse*(self: Outline, details: seq[Variant]) =
  let defs = @[toVariant(0), toVariant(1)]
  let p = applyDefaults(details, defs)
  self.color = p[0].toInt()
  self.size = p[1].toInt()
