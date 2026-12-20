## Automatic variant type casting and string conversion.

import std/strutils
import ../util/variant
import ../util/color

proc convertFrom*(input: Variant): Variant =
  if input.kind == vkString:
    let s = input.toString().strip()
    if s == "true": return toVariant(true)
    if s == "false": return toVariant(false)
    try:
      if '.' in s: return toVariant(parseFloat(s))
      else: return toVariant(parseInt(s))
    except ValueError:
      return input
  input

proc convertTo*(input: Variant, targetType: string): Variant =
  case targetType.toLowerAscii()
  of "string":
    toVariant(input.toString())
  of "bool":
    toVariant(input.toBool())
  of "int":
    toVariant(input.toInt())
  of "float":
    toVariant(input.toNumber())
  of "color":
    toVariant(fromString(input.toString()).toInt())
  else:
    input
