import ../util/variant
import ./filter
export filter

type
  HueRotate* = ref object of Filter
    angleDegree*: float

proc newHueRotate*(angle: float = 1.0): HueRotate =
  HueRotate(angleDegree: angle)

method parse*(self: HueRotate, details: seq[Variant]) =
  let defs = @[toVariant(1.0)]
  let p = applyDefaults(details, defs)
  self.angleDegree = p[0].toNumber()
