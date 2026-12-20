## Conditional expression lines inside a translation string, e.g. `[0]=1: One item`, `[0] in 2...4: few`, `_: default`.
## Faithful port of haxe.ui.locale.LocaleStringExpression / LocaleStringExpressionBlock.

import std/[strutils, math]
import ../util/variant

type
  OpKind = enum
    opEquals, opLessThan, opGreaterThan, opLessThanOrEquals, opGreaterThanOrEquals,
    opRange, opModulus, opList, opValue

  Operation = ref object
    case kind: OpKind
    of opEquals, opLessThan, opGreaterThan, opLessThanOrEquals, opGreaterThanOrEquals:
      sub: Operation
    of opRange:
      rangeStart, rangeEnd: float
    of opModulus:
      modulus: float
      modSub: Operation
    of opList:
      values: seq[float]
    of opValue:
      value: string

  LocaleStringExpression* = ref object
    isDefault*: bool
    varName*: string
    expression: Operation
    expressionResult*: string

  LocaleStringExpressionBlock* = ref object
    expressions*: seq[LocaleStringExpression]

# resolves a bare name (e.g. a shared range definition) to its translated text; set by the manager
var gExpressionLookup*: proc(id: string): string {.closure.} = nil

proc nanFloat(): float = NaN

proc parseF(s: string): float =
  try: parseFloat(s.strip()) except ValueError: nanFloat()

proc paramAt(params: openArray[Variant], i: int): Variant =
  if i >= 0 and i < params.len: params[i] else: newVariant()

proc evalOp(varValue: Variant, op: Operation): Variant =
  ## Haxe `eval`: returns the operand to compare with (Value/List/Modulus) or a boolean for comparisons
  case op.kind
  of opEquals:
    var r = false
    if varValue.isNumber:
      let a = varValue.toNumber()
      let b = parseF(evalOp(varValue, op.sub).toString())
      r = a == b
    else:
      r = varValue.toString() == evalOp(varValue, op.sub).toString()
    toVariant(r)
  of opLessThan, opGreaterThan, opLessThanOrEquals, opGreaterThanOrEquals:
    var r = false
    if varValue.isNumber:
      let a = varValue.toNumber()
      let b = parseF(evalOp(varValue, op.sub).toString())
      case op.kind
      of opLessThan: r = a < b
      of opGreaterThan: r = a > b
      of opLessThanOrEquals: r = a <= b
      else: r = a >= b
    toVariant(r)
  of opRange:
    toVariant(varValue.isNumber and varValue.toNumber() >= op.rangeStart and varValue.toNumber() <= op.rangeEnd)
  of opValue:
    toVariant(op.value)
  of opList:
    var found = newVariant()
    for v in op.values:
      if varValue.isNumber and v == varValue.toNumber():
        found = toVariant(v); break
    found      # the list item is returned so Equals matches it
  of opModulus:
    let r = if varValue.isNumber: floorMod(varValue.toNumber(), op.modulus) else: nanFloat()
    evalOp(toVariant(r), op.modSub)

proc evaluate*(self: LocaleStringExpression, params: openArray[Variant]): bool =
  if self.expression.isNil: return false
  var idx = 0
  if self.varName == "[1]": idx = 1
  elif self.varName == "[2]": idx = 2
  elif self.varName == "[3]": idx = 3
  let r = evalOp(paramAt(params, idx), self.expression)
  r.isBool and r.toBool()

proc isOperatorChar(ch: char): bool = ch in {'=', '<', '>', '%', ' '}

proc parseOperation(s: string): Operation =
  let t = s.strip()
  if t.startsWith(">="): Operation(kind: opGreaterThanOrEquals, sub: parseOperation(t[2 .. ^1]))
  elif t.startsWith("<="): Operation(kind: opLessThanOrEquals, sub: parseOperation(t[2 .. ^1]))
  elif t.startsWith(">"): Operation(kind: opGreaterThan, sub: parseOperation(t[1 .. ^1]))
  elif t.startsWith("<"): Operation(kind: opLessThan, sub: parseOperation(t[1 .. ^1]))
  elif t.startsWith("="): Operation(kind: opEquals, sub: parseOperation(t[1 .. ^1]))
  elif t.startsWith("mod "):
    let m = t[3 .. ^1].strip()
    var n = -1
    for i in 0 ..< m.len:
      if isOperatorChar(m[i]): n = i; break
    if n != -1:
      Operation(kind: opModulus, modulus: parseF(m[0 ..< n]), modSub: parseOperation(m[n .. ^1]))
    else: Operation(kind: opValue, value: t)
  elif t.startsWith("in "):
    let range = t[2 .. ^1].strip().split("...")
    Operation(kind: opRange, rangeStart: parseF(range[0]), rangeEnd: (if range.len > 1: parseF(range[1]) else: nanFloat()))
  elif '|' in t:
    var vals: seq[float]
    for p in t.split('|'):
      if p.strip().len > 0: vals.add parseF(p)
    Operation(kind: opList, values: vals)
  else:
    Operation(kind: opValue, value: t)

proc extractExpression(self: LocaleStringExpression, expr: string): Operation =
  var n = -1
  for i in 0 ..< expr.len:
    if isOperatorChar(expr[i]): n = i; break
  if n == -1: return nil
  self.varName = expr[0 ..< n].strip()
  parseOperation(expr[n .. ^1].strip())

proc parse*(self: LocaleStringExpression, line: string) =
  let s = line.strip()
  let n = s.find(':')
  if n == -1: return
  let expr = s[0 ..< n].strip()
  self.expressionResult = s[n + 1 .. ^1].strip()
  if expr == "_":
    self.isDefault = true
    return
  self.expression = self.extractExpression(expr)
  if self.expression.isNil and not gExpressionLookup.isNil:
    let replacement = gExpressionLookup(expr)
    if replacement.len > 0 and replacement != expr:
      self.expression = self.extractExpression(replacement)

proc newLocaleStringExpression*(): LocaleStringExpression = LocaleStringExpression()

proc parse*(self: LocaleStringExpressionBlock, text: string) =
  self.expressions = @[]
  for l in text.strip().split('\n'):
    let e = newLocaleStringExpression()
    e.parse(l)
    self.expressions.add e

proc evaluate*(self: LocaleStringExpressionBlock, params: openArray[Variant]): string =
  var found = false
  for e in self.expressions:
    if e.isDefault: continue
    if e.evaluate(params):
      result = e.expressionResult; found = true; break
  if not found:
    for e in self.expressions:
      if e.isDefault: return e.expressionResult

proc newLocaleStringExpressionBlock*(): LocaleStringExpressionBlock = LocaleStringExpressionBlock()
