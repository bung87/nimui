## Hierarchical configuration trees with dot-notation and xpath-like selector queries.

import std/[strutils, tables]

type
  GenericConfig* = ref object
    values*: Table[string, string]
    sections*: Table[string, seq[GenericConfig]]

var gConfigQueryCache = initTable[string, string]()

proc newGenericConfig*(): GenericConfig =
  GenericConfig(
    values: initTable[string, string](),
    sections: initTable[string, seq[GenericConfig]]()
  )

proc addSection*(self: GenericConfig, name: string): GenericConfig =
  result = newGenericConfig()
  if not self.sections.hasKey(name):
    self.sections[name] = @[]
  self.sections[name].add(result)

proc findBy*(self: GenericConfig, section: string, field: string = "", value: string = ""): GenericConfig =
  if not self.sections.hasKey(section):
    return nil
  let arr = self.sections[section]
  if arr.len == 0:
    return nil
  if field.len == 0 and value.len == 0:
    return arr[0]

  let valLower = value.toLowerAscii()
  for item in arr:
    if item.values.hasKey(field):
      if item.values[field] == value or item.values[field].toLowerAscii() == valLower:
        return item
  nil

proc query*(self: GenericConfig, q: string, defaultValue: string = ""): string =
  if gConfigQueryCache.hasKey(q):
    return gConfigQueryCache[q]

  var current = self
  let segments = q.split('.')
  var finalVal = defaultValue

  for i, seg in segments:
    if '[' in seg and seg.endsWith(']'):
      let bOpen = seg.find('[')
      let secName = seg[0 ..< bOpen]
      let inside = seg[bOpen + 1 .. ^2]
      let eqIdx = inside.find('=')
      if eqIdx != -1:
        let fld = inside[0 ..< eqIdx].strip()
        let val = inside[eqIdx + 1 .. ^1].strip()
        current = current.findBy(secName, fld, val)
    elif seg.startsWith('@'):
      let attr = seg[1 .. ^1]
      finalVal = current.values.getOrDefault(attr, defaultValue)
      break
    else:
      current = current.findBy(seg)

    if current.isNil:
      gConfigQueryCache[q] = defaultValue
      return defaultValue

  if current != nil and finalVal == defaultValue and current.values.hasKey("value"):
    finalVal = current.values["value"]

  gConfigQueryCache[q] = finalVal
  finalVal

proc queryBool*(self: GenericConfig, q: string, defaultValue: bool = false): bool =
  let res = self.query(q, "")
  if res.len == 0: return defaultValue
  res.toLowerAscii() in ["true", "1", "yes"]

proc queryValues*(self: GenericConfig, q: string): Table[string, string] =
  var current = self
  for seg in q.split('.'):
    current = current.findBy(seg)
    if current.isNil:
      return initTable[string, string]()
  current.values
