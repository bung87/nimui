## Box shadow filter supporting inset, spreads, and alpha channels.

import ../util/variant
import ./filter
export filter

type
  BoxShadow* = ref object of Filter
    offsetX*: float
    offsetY*: float
    color*: int
    alpha*: float
    blurRadius*: float
    spreadRadius*: float
    inset*: bool

proc newBoxShadow*(): BoxShadow =
  BoxShadow(
    offsetX: 2.0, offsetY: 2.0, color: 0,
    alpha: 0.1, blurRadius: 1.0, spreadRadius: 0.0,
    inset: false
  )

method parse*(self: BoxShadow, details: seq[Variant]) =
  let defs = @[
    toVariant(2.0), toVariant(2.0), toVariant(0),
    toVariant(0.1), toVariant(1.0), toVariant(0.0),
    toVariant(false)
  ]
  let p = applyDefaults(details, defs)
  self.offsetX = p[0].toNumber()
  self.offsetY = p[1].toNumber()
  self.color = p[2].toInt()
  self.alpha = p[3].toNumber()
  self.blurRadius = p[4].toNumber()
  self.spreadRadius = p[5].toNumber()
  self.inset = p[6].toBool()
