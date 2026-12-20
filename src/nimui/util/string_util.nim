## String transformations, casing modifications, and numerical typography formatters.

import std/[strutils, math]

proc capitalizeFirstLetter*(s: string): string =
  if s.len == 0: return ""
  toUpperAscii(s[0]) & s[1 .. ^1]

proc uncapitalizeFirstLetter*(s: string): string =
  if s.len == 0: return ""
  toLowerAscii(s[0]) & s[1 .. ^1]

proc capitalizeDelim*(s: string, delimiter: char): string =
  var res = ""
  var capNext = false
  for ch in s:
    if ch == delimiter:
      capNext = true
    else:
      if capNext:
        res.add(toUpperAscii(ch))
        capNext = false
      else:
        res.add(ch)
  res

proc capitalizeHyphens*(s: string): string {.inline.} =
  capitalizeDelim(s, '-')

proc toDashes*(s: string, toLower: bool = true): string =
  var res = ""
  for i, ch in s:
    if ch in {'A'..'Z'} and i > 0 and s[i - 1] notin {'A'..'Z', '-'}:
      res.add('-')
      res.add(if toLower: toLowerAscii(ch) else: ch)
    else:
      res.add(if toLower: toLowerAscii(ch) else: ch)
  res

proc splitOnCapitals*(s: string, toLower: bool = true): seq[string] =
  toDashes(s, toLower).split('-')

proc rpad*(s: string, count: int, c: char = ' '): string =
  result = s
  while result.len < count:
    result.add(c)

proc padDecimal*(v: float, precision: int): string =
  var s = $v
  if precision <= 0: return s
  let dot = s.find('.')
  if dot == -1:
    s.add('.')
    return rpad(s, s.len + precision, '0')
  let curDecimals = s.len - dot - 1
  if curDecimals < precision:
    return rpad(s, s.len + (precision - curDecimals), '0')
  s[0 .. dot + precision]

proc formatNumber*(n: float, precision: int = 0, standardNotation: bool = true, includeSpace: bool = false): string =
  const
    Thousand = 1000.0
    Million  = 1000000.0
    Billion  = 1000000000.0

  if standardNotation:
    let a = abs(n)
    var num = n
    var suffix = ""

    if a >= Billion:
      suffix = "B"
      num = n / Billion
    elif a >= Million:
      suffix = "M"
      num = n / Million
    elif a >= Thousand:
      suffix = "K"
      num = n / Thousand

    var formatted = padDecimal(round(num * (10.0 ^ precision)) / (10.0 ^ precision), precision)
    if suffix.len > 0:
      if includeSpace: formatted.add(' ')
      formatted.add(suffix)
    return formatted
  else:
    # Comma separation
    let s = padDecimal(n, precision)
    let dot = s.find('.')
    let intPart = if dot != -1: s[0 ..< dot] else: s
    let decPart = if dot != -1: s[dot .. ^1] else: ""

    var withCommas = ""
    var count = 0
    for i in countdown(intPart.len - 1, 0):
      withCommas = intPart[i] & withCommas
      inc count
      if count == 3 and i > 0 and intPart[i - 1] in {'0'..'9'}:
        withCommas = ',' & withCommas
        count = 0
    return withCommas & decPart
