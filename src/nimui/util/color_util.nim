## Color space transformations (HSL, HSV, RGB), interpolations, and gradients.

import std/math
import ./color
import ./math_util

type
  HSL* = object
    h*: float
    s*: float
    l*: float

  HSV* = object
    h*: float
    s*: float
    v*: float

  RGBF* = object
    r*: float
    g*: float
    b*: float

proc toHSL*(c: Color): HSL =
  let r = float(c.r) / 255.0
  let g = float(c.g) / 255.0
  let b = float(c.b) / 255.0

  let minVal = math_util.min([r, g, b])
  let maxVal = math_util.max([r, g, b])
  let delta = maxVal - minVal
  var h = 0.0
  var s = 0.0
  let l = (maxVal + minVal) / 2.0

  if delta != 0.0:
    s = if l < 0.5: delta / (maxVal + minVal) else: delta / (2.0 - maxVal - minVal)
    if r == maxVal:
      h = (g - b) / delta + (if g < b: 6.0 else: 0.0)
    elif g == maxVal:
      h = (b - r) / delta + 2.0
    else:
      h = (r - g) / delta + 4.0
    h *= 60.0

  HSL(h: math.round(h), s: s * 100.0, l: l * 100.0)

proc fromHSL*(hue: float, saturation: float, luminosity: float): Color =
  let sat = saturation / 100.0
  let lum = luminosity / 100.0

  proc helper(d: float, s: float, l: float): float =
    let m2 = if l <= 0.5: l * (1.0 + s) else: l + s - l * s
    let m1 = 2.0 * l - m2
    let cd = wrapCircular(d, 360.0)
    if cd < 60.0:
      return m1 + (m2 - m1) * cd / 60.0
    elif cd < 180.0:
      return m2
    elif cd < 240.0:
      return m1 + (m2 - m1) * (240.0 - cd) / 60.0
    return m1

  let r = int(math.round(helper(hue + 120.0, sat, lum) * 255.0))
  let g = int(math.round(helper(hue, sat, lum) * 255.0))
  let b = int(math.round(helper(hue - 120.0, sat, lum) * 255.0))
  fromComponents(r, g, b, 255)

proc toHSV*(c: Color): HSV =
  let r = float(c.r) / 255.0
  let g = float(c.g) / 255.0
  let b = float(c.b) / 255.0

  let minVal = math_util.min([r, g, b])
  let maxVal = math_util.max([r, g, b])
  let delta = maxVal - minVal
  var h = 0.0
  var s = 0.0
  let v = maxVal

  if delta != 0.0:
    s = delta / maxVal
  else:
    return HSV(h: 0.0, s: 0.0, v: v * 100.0)

  if r == maxVal:
    h = (g - b) / delta
  elif g == maxVal:
    h = 2.0 + (b - r) / delta
  else:
    h = 4.0 + (r - g) / delta

  h *= 60.0
  if h < 0.0:
    h += 360.0

  HSV(h: math.round(h), s: s * 100.0, v: v * 100.0)

proc fromHSV*(hue: float, saturation: float, value: float): Color =
  if saturation == 0.0:
    let iv = int(value)
    return fromComponents(iv, iv, iv, 255)

  let sat = saturation / 100.0
  let val = value / 100.0

  let h = hue / 60.0
  let i = int(floor(h))
  let f = h - float(i)
  let p = val * (1.0 - sat)
  let q = val * (1.0 - f * sat)
  let t = val * (1.0 - (1.0 - f) * sat)

  var r, g, b: float
  case i mod 6
  of 0: r = val; g = t;   b = p
  of 1: r = q;   g = val; b = p
  of 2: r = p;   g = val; b = t
  of 3: r = p;   g = q;   b = val
  of 4: r = t;   g = p;   b = val
  else: r = val; g = p;   b = q

  fromComponents(int(math.round(r * 255.0)), int(math.round(g * 255.0)), int(math.round(b * 255.0)), 255)

proc hsvToRGBF*(hue: float, saturation: float, value: float): RGBF =
  let sat = saturation / 100.0
  let val = value / 100.0

  let h = hue / 60.0
  let i = int(floor(h))
  let f = h - float(i)
  let p = val * (1.0 - sat)
  let q = val * (1.0 - f * sat)
  let t = val * (1.0 - (1.0 - f) * sat)

  var r, g, b: float
  case i mod 6
  of 0: r = val; g = t;   b = p
  of 1: r = q;   g = val; b = p
  of 2: r = p;   g = val; b = t
  of 3: r = p;   g = q;   b = val
  of 4: r = t;   g = p;   b = val
  else: r = val; g = p;   b = q

  result.r = r * 255.0; result.g = g * 255.0; result.b = b * 255.0   # filled in place: an object literal result is deep-copied on the JS target

proc rgbToGray*(r, g, b: float): int {.inline.} =
  int(math.round((0.3 * r) + (0.59 * g) + (0.11 * b)))

proc rgbfToHSV*(r, g, b: float): HSV =
  let nr = r / 255.0
  let ng = g / 255.0
  let nb = b / 255.0

  let minVal = math_util.min([nr, ng, nb])
  let maxVal = math_util.max([nr, ng, nb])
  let delta = maxVal - minVal
  var h = 0.0
  var s = 0.0
  let v = maxVal

  if delta != 0.0:
    s = delta / maxVal
  else:
    return HSV(h: 0.0, s: 0.0, v: v * 100.0)

  if nr == maxVal:
    h = (ng - nb) / delta
  elif ng == maxVal:
    h = 2.0 + (nb - nr) / delta
  else:
    h = 4.0 + (nr - ng) / delta

  h *= 60.0
  if h < 0.0:
    h += 360.0

  HSV(h: h, s: s * 100.0, v: v * 100.0)

proc buildColorArray*(startColor: Color, endColor: Color, size: int): seq[Color] =
  ## Generates a linear interpolated color gradient palette.
  if size <= 0:
    return @[]
  if size == 1:
    return @[startColor]

  result = newSeqOfCap[Color](size)
  let r1 = float(startColor.r)
  let g1 = float(startColor.g)
  let b1 = float(startColor.b)
  let r2 = float(endColor.r)
  let g2 = float(endColor.g)
  let b2 = float(endColor.b)

  let steps = float(size - 1)
  let ri = (r2 - r1) / steps
  let gi = (g2 - g1) / steps
  let bi = (b2 - b1) / steps

  var curR = r1
  var curG = g1
  var curB = b1

  for _ in 0 ..< size:
    result.add(fromComponents(int(math.round(curR)), int(math.round(curG)), int(math.round(curB)), 255))
    curR += ri
    curG += gi
    curB += bi

proc parseColor*(s: string): Color {.inline.} =
  color.fromString(s)
