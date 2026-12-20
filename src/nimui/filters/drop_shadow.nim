## Angular drop shadow filter.

import ../util/variant
import ./filter
export filter

type
  DropShadow* = ref object of Filter
    distance*: float
    angle*: float
    color*: int
    alpha*: float
    blurX*: float
    blurY*: float
    strength*: float
    quality*: int
    inner*: bool

proc newDropShadow*(): DropShadow =
  DropShadow(
    distance: 4.0, angle: 45.0, color: 0, alpha: 1.0,
    blurX: 4.0, blurY: 4.0, strength: 1.0, quality: 1, inner: false
  )

method parse*(self: DropShadow, details: seq[Variant]) =
  let defs = @[
    toVariant(4.0), toVariant(45.0), toVariant(0), toVariant(1.0),
    toVariant(4.0), toVariant(4.0), toVariant(1.0), toVariant(1),
    toVariant(false), toVariant(false), toVariant(false)
  ]
  let p = applyDefaults(details, defs)
  self.distance = p[0].toNumber()
  self.angle = p[1].toNumber()
  self.color = p[2].toInt()
  self.alpha = p[3].toNumber()
  self.blurX = p[4].toNumber()
  self.blurY = p[5].toNumber()
  self.strength = p[6].toNumber()
  self.quality = p[7].toInt()
  self.inner = p[8].toBool()
