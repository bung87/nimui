## Translation string: literal text, `[0]`..`[3]` parameters, `{ ... }` expression blocks and `{{id}}` sub-lookups.
## Faithful port of haxe.ui.locale.LocaleString.

import std/strutils
import ../util/variant
import ./formats
import ./locale_expression

type
  PartKind = enum pkLiteral, pkBlock
  LocaleStringPart = object
    case kind: PartKind
    of pkLiteral: text: string
    of pkBlock: blk: LocaleStringExpressionBlock

  LocaleString* = ref object
    id*: string
    parts: seq[LocaleStringPart]
    isSimple: bool
    cachedValue: string
    hasCache: bool

# resolves `{{id}}` found inside a built string; set by the manager
var gSubLookup*: proc(id: string): string {.closure.} = nil

proc newLocaleString*(): LocaleString = LocaleString(isSimple: true)

proc formatParam(p: Variant): string =
  if p.isFloat: ($p.toFloat()).replace(".", decimalSeparator())
  elif p.isArray:
    "[" & p.toString() & "]"
  else: p.toString()

proc parse*(self: LocaleString, s: string) =
  ## s is `id=value`
  self.parts = @[]
  let n = s.find('=')
  if n == -1: return
  self.id = s[0 ..< n].strip()
  let value = s[n + 1 .. ^1].strip()
  var inExpression = false
  var part = ""
  for ch in value:
    case ch
    of '{':
      if part.len > 0: self.parts.add LocaleStringPart(kind: pkLiteral, text: part)
      inExpression = true
      part = ""
    of '}':
      if part.len > 0:
        let b = newLocaleStringExpressionBlock()
        b.parse(part)
        self.parts.add LocaleStringPart(kind: pkBlock, blk: b)
      inExpression = false
      part = ""
    else: part.add ch
  if part.len > 0: self.parts.add LocaleStringPart(kind: pkLiteral, text: part)
  for p in self.parts:
    if p.kind == pkBlock and p.blk.expressions.len > 0:
      self.isSimple = false
      break

proc build*(self: LocaleString, params: openArray[Variant] = []): string =
  if self.isSimple and self.hasCache: return self.cachedValue
  var started = false
  var res = ""
  for p in self.parts:
    started = true
    case p.kind
    of pkLiteral: res.add p.text
    of pkBlock: res.add p.blk.evaluate(params)
  if not started: res = self.id
  if self.isSimple:
    for marker in ["[0]", "[1]", "[2]", "[3]"]:
      if marker in res: self.isSimple = false
    if "{{" in res and "}}" in res: self.isSimple = false
  for i in 0 ..< min(4, params.len):
    if not params[i].isNull: res = res.replace("[" & $i & "]", formatParam(params[i]))
  if "{{" in res and not gSubLookup.isNil:
    # DEVIATION: Haxe reuses stale offsets after the first substitution (drops text with 2+ placeholders)
    var outS = ""
    var pos = 0
    while true:
      let n1 = res.find("{{", pos)
      if n1 == -1: break
      let n2 = res.find("}}", n1)
      if n2 == -1: break
      outS.add res[pos ..< n1]
      outS.add gSubLookup(res[n1 + 2 ..< n2])
      pos = n2 + 2
    outS.add res[pos .. ^1]
    res = outS
  if self.isSimple:
    self.cachedValue = res
    self.hasCache = true
  res
