## Parsing, conversion, and extraction utilities for CSS Value expressions.

import std/[strutils, options]
import ../constants/unit_time
import ../util/color
import ../util/variant
import ./dimension
import ./easing_function
import ./value
import std/tables

type
  CssFunctionProc* = proc(args: seq[Value]): Variant {.closure.}

var gCssFunctions = initTable[string, CssFunctionProc]()

proc registerCssFunction*(name: string, fn: CssFunctionProc) =
  gCssFunctions[name] = fn

proc hasCssFunction*(name: string): bool =
  gCssFunctions.hasKey(name)

proc getCssFunction*(name: string): CssFunctionProc =
  gCssFunctions.getOrDefault(name)


proc isNumeric(s: string): bool =
  if s.len == 0: return false
  var hasDot = false
  var start = 0
  if s[0] in {'+', '-'}:
    if s.len == 1: return false
    start = 1
  for i in start ..< s.len:
    if s[i] == '.':
      if hasDot: return false
      hasDot = true
    elif s[i] notin {'0'..'9'}:
      return false
  true

proc splitParams(s: string): seq[string] =
  result = @[]
  var counter = 0
  var startParam = 0
  for i, ch in s:
    if ch == ',' and counter == 0:
      result.add(s[startParam ..< i].strip())
      startParam = i + 1
    elif ch == '(':
      inc counter
    elif ch == ')':
      dec counter
  if startParam < s.len:
    result.add(s[startParam .. ^1].strip())

proc extractCalls(s: string): seq[string] =
  result = @[]
  var counter = 0
  var startCall = 0
  var startParams = -1

  for i, ch in s:
    if ch == '(':
      if startParams == -1:
        startParams = i
      inc counter
    elif ch == ')':
      dec counter

    if startParams != -1 and counter == 0:
      let preParams = s[startCall ..< startParams]
      let words = preParams.split(' ')
      for j, rawWord in words:
        let word = rawWord.strip()
        if j == words.len - 1:
          let funcParams = s[startParams .. i]
          result.add(word & funcParams)
        elif word.len > 0:
          result.add(word)
      startCall = i + 1
      startParams = -1

proc parse*(s: string): Value =
  let clean = s.strip()
  if clean.len == 0 or clean == "none":
    return valNone()

  let hasSpace = ' ' in clean

  if not hasSpace and clean.endsWith("%"):
    try: return valDimension(dimPercent(parseFloat(clean[0 .. ^2])))
    except ValueError: discard
  elif not hasSpace and clean.endsWith("px"):
    try: return valDimension(dimPx(parseFloat(clean[0 .. ^3])))
    except ValueError: discard
  elif not hasSpace and clean.endsWith("vw"):
    try: return valDimension(dimVw(parseFloat(clean[0 .. ^3])))
    except ValueError: discard
  elif not hasSpace and clean.endsWith("vh"):
    try: return valDimension(dimVh(parseFloat(clean[0 .. ^3])))
    except ValueError: discard
  elif not hasSpace and clean.endsWith("rem"):
    try: return valDimension(dimRem(parseFloat(clean[0 .. ^4])))
    except ValueError: discard
  elif not hasSpace and clean.endsWith("ms"):
    try: return valTime(parseFloat(clean[0 .. ^3]), UnitTime.Milliseconds)
    except ValueError: discard
  elif not hasSpace and clean.endsWith("s") and not clean.endsWith("ms") and clean.len > 1 and clean[^2] in {'0'..'9'}:
    try: return valTime(parseFloat(clean[0 .. ^2]), UnitTime.Seconds)
    except ValueError: discard
  elif isValidColor(clean):
    return valColor(fromString(clean).toInt())
  elif (clean.startsWith("\"") and clean.endsWith("\"")) or (clean.startsWith("'") and clean.endsWith("'")):
    return valString(clean[1 .. ^2])
  elif clean == "true":
    return valBool(true)
  elif clean == "false":
    return valBool(false)
  elif isNumeric(clean):
    return valNumber(parseFloat(clean))

  if '(' in clean and clean.endsWith(')'):
    let calls = extractCalls(clean)
    if calls.len <= 1:
      let n = clean.find('(')
      let fnName = clean[0 ..< n].strip()
      var rawParams = clean[n + 1 .. ^2]
      if fnName == "calc":
        rawParams = "'" & rawParams & "'"
      var args: seq[Value] = @[]
      for p in splitParams(rawParams):
        args.add(parse(p))
      return valCall(fnName, args)
    else:
      var comp: seq[Value] = @[]
      for callStr in calls:
        comp.add(parse(callStr))
      return valComposite(comp)
  elif ' ' in clean:
    var comp: seq[Value] = @[]
    for part in clean.split(' '):
      let trimmed = part.strip()
      if trimmed.len > 0:
        comp.add(parse(trimmed))
    return valComposite(comp)
  else:
    return valConstant(clean)

proc call*(fnName: string, args: seq[Value]): Variant =
  if hasCssFunction(fnName):
    return getCssFunction(fnName)(args)
  newVariant()

proc stringValue*(v: Value): string =
  if v.isNil: return ""
  case v.kind
  of vkString: v.strVal
  of vkConstant: v.constVal
  of vkNumber: $v.numVal
  of vkBool: $v.boolVal
  of vkCall: $call(v.fnName, v.fnArgs)
  else: ""

proc intValue*(v: Value): Option[int] =
  if v.isNil: return none(int)
  case v.kind
  of vkColor: some(v.colVal)
  of vkNumber: some(int(v.numVal))
  of vkDimension: some(int(v.dimVal.value))
  of vkCall: some(call(v.fnName, v.fnArgs).toInt())
  else: none(int)

proc floatValue*(v: Value): Option[float] =
  if v.isNil: return none(float)
  case v.kind
  of vkNumber: some(v.numVal)
  of vkColor: some(float(v.colVal))
  of vkDimension: some(v.dimVal.value)
  of vkCall: some(call(v.fnName, v.fnArgs).toNumber())
  else: none(float)

proc boolValue*(v: Value): Option[bool] =
  if v.isNil: return none(bool)
  case v.kind
  of vkBool: some(v.boolVal)
  of vkConstant: some(v.constVal == "true")
  of vkString: some(v.strVal == "true")
  else: none(bool)

proc none*(v: Value): bool =
  v.isNil or v.kind == vkNone

proc percent*(v: Value): Option[float] =
  if v.isNil: return none(float)
  if v.kind == vkDimension and v.dimVal.kind == dimPercent:
    return some(v.dimVal.value)
  none(float)

proc constant*(v: Value, required: string): bool =
  if v.isNil: return false
  v.kind == vkConstant and v.constVal == required



proc calcDimension*(v: Value, screenWidth = 800.0, screenHeight = 600.0, pixelsPerRem = 16.0): Option[float] =
  if v.isNil: return none(float)
  case v.kind
  of vkDimension:
    case v.dimVal.kind
    of dimPx: some(v.dimVal.value)
    of dimVw: some(v.dimVal.value / 100.0 * screenWidth)
    of dimVh: some(v.dimVal.value / 100.0 * screenHeight)
    of dimRem: some(v.dimVal.value * pixelsPerRem)
    else: none(float)
  of vkNumber: some(v.numVal)
  of vkCall:
    let res = call(v.fnName, v.fnArgs)
    if res.isNumber: some(res.toNumber()) else: none(float)
  else: none(float)

proc calcEasing*(v: Value): Option[EasingFunction] =
  if v.isNil: return none(EasingFunction)
  case v.kind
  of vkString, vkConstant:
    var res: EasingFunction
    let sv = if v.kind == vkString: v.strVal else: v.constVal
    if tryParseEasingFunction(sv, res):
      return some(res)
    none(EasingFunction)
  else: none(EasingFunction)

proc any*(v: Value): Variant =
  if v.isNil: return newVariant()
  case v.kind
  of vkNumber: toVariant(v.numVal)
  of vkDimension:
    if v.dimVal.kind == dimPx: toVariant(v.dimVal.value) else: newVariant()
  of vkColor: toVariant(v.colVal)
  of vkBool: toVariant(v.boolVal)
  of vkString: toVariant(v.strVal)
  of vkConstant: toVariant(v.constVal)
  of vkCall: call(v.fnName, v.fnArgs)
  else: newVariant()

proc array*(vl: seq[Value]): seq[Variant] =
  result = @[]
  for v in vl:
    let a = any(v)
    if not a.isNull:
      result.add(a)

proc composite*(value: Value): seq[Value] =
  if value.isNil: return @[]
  case value.kind
  of vkComposite: value.compList
  of vkDimension, vkNumber, vkString, vkConstant, vkColor: @[value]
  else: @[]

proc compositeParts*(value: Value): int =
  if value.isNil: 0
  elif value.kind == vkComposite: value.compList.len
  else: 0

proc time*(value: Value): Option[float] =
  if value.isNil: return none(float)
  case value.kind
  of vkTime:
    case value.timeUnit
    of UnitTime.Seconds: some(value.timeVal)
    of UnitTime.Milliseconds: some(value.timeVal / 1000.0)
  of vkNumber: some(value.numVal)
  else: none(float)

proc variant*(value: Value): Variant =
  any(value)
