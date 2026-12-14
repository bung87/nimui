## Evaluator and registry for CSS procedural expressions (rgb, min, max, clamp, lighten, darken).

import std/[tables, math, options]
import ../util/color
import ../util/color_util
import ../util/variant
import ../core/platform
import ./value
import ./value_tools
import ./style_lookup_map

proc evalMin*(args: seq[Value]): Variant =
  var minVal = Inf
  for arg in args:
    let opt = calcDimension(arg)
    if opt.isSome:
      if opt.get() < minVal:
        minVal = opt.get()
  toVariant(minVal)

proc evalMax*(args: seq[Value]): Variant =
  var maxVal = -Inf
  for arg in args:
    let opt = calcDimension(arg)
    if opt.isSome:
      if opt.get() > maxVal:
        maxVal = opt.get()
  toVariant(maxVal)

proc evalClamp*(args: seq[Value]): Variant =
  if args.len < 3: return newVariant()
  let valOpt = calcDimension(args[0])
  let minOpt = calcDimension(args[1])
  let maxOpt = calcDimension(args[2])
  if valOpt.isNone or minOpt.isNone or maxOpt.isNone:
    return newVariant()
  let v = valOpt.get()
  let mi = minOpt.get()
  let ma = maxOpt.get()
  if v < mi: toVariant(mi)
  elif v > ma: toVariant(ma)
  else: toVariant(v)

proc evalRgb*(args: seq[Value]): Variant =
  if args.len < 3: return newVariant()
  let r = intValue(args[0]).get(0)
  let g = intValue(args[1]).get(0)
  let b = intValue(args[2]).get(0)
  toVariant(fromComponents(r, g, b, 255).toInt())

proc evalPlatformColor*(args: seq[Value]): Variant =
  if args.len < 1: return newVariant()
  let name = stringValue(args[0])
  toVariant(platform.instance().getColor(name))

proc evalLookup*(args: seq[Value]): Variant =
  if args.len < 1: return newVariant()
  let name = stringValue(args[0])
  style_lookup_map.instance().get(name)

proc evalLighten*(args: seq[Value]): Variant =
  if args.len < 2: return newVariant()
  let c = Color(uint32(intValue(args[0]).get(0)))
  let amount = float(intValue(args[1]).get(0))
  let hsl = toHSL(c)
  let diffL = (100.0 - hsl.l) * amount / 100.0
  let newCol = fromHSL(hsl.h, hsl.s, hsl.l + diffL)
  toVariant(newCol.toInt())

proc evalDarken*(args: seq[Value]): Variant =
  if args.len < 2: return newVariant()
  let c = Color(uint32(intValue(args[0]).get(0)))
  let amount = float(intValue(args[1]).get(0))
  let hsl = toHSL(c)
  let diffL = hsl.l * amount / 100.0
  let newCol = fromHSL(hsl.h, hsl.s, hsl.l - diffL)
  toVariant(newCol.toInt())

# Initialize core built-in CSS function table
registerCssFunction("min", evalMin)
registerCssFunction("max", evalMax)
registerCssFunction("clamp", evalClamp)
registerCssFunction("rgb", evalRgb)
registerCssFunction("platform-color", evalPlatformColor)
registerCssFunction("lookup", evalLookup)
registerCssFunction("lighten", evalLighten)
registerCssFunction("darken", evalDarken)
