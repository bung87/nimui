## Parsed CSS selector composed of multiple hierarchical SelectorParts.

import std/strutils
import ./selector_part

type
  Selector* = ref object
    parts*: seq[SelectorPart]

proc newSelector*(selectorStr: string): Selector =
  result = Selector(parts: @[])
  let s = selectorStr.replace(">", " > ")
  let tokens = s.splitWhitespace()

  var parentPart: SelectorPart = nil
  var nextDirect = false

  for token in tokens:
    if token == ">":
      nextDirect = true
      continue

    var current = newSelectorPart()
    if nextDirect:
      current.direct = true
      nextDirect = false
    current.parent = parentPart

    let p1 = token.split(':')
    if p1.len > 1:
      current.pseudoClass = p1[1]

    let main = p1[0]
    if main.startsWith("."):
      current.className = main[1 .. ^1]
    else:
      let p2 = main.split('.')
      if p2[0].startsWith("#"):
        current.id = p2[0][1 .. ^1]
      else:
        current.nodeName = p2[0].toLowerAscii()
      if p2.len > 1:
        current.className = p2[1]

    result.parts.add(current)
    parentPart = current

proc `$`*(self: Selector): string =
  var items: seq[string] = @[]
  for p in self.parts:
    items.add($p)
  items.join(" ")
