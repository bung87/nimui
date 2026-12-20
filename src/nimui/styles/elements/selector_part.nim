## Individual segment within a hierarchical CSS selector.

import std/strutils

type
  SelectorPart* = ref object
    parent*: SelectorPart
    pseudoClass*: string
    className*: string
    id*: string
    nodeName*: string
    direct*: bool
    cachedParts: seq[string]
    cachedPseudo: string        # ":" & pseudoClass, built once

proc newSelectorPart*(): SelectorPart =
  SelectorPart(cachedParts: @[])

iterator classParts*(self: SelectorPart): string =
  ## the dot separated class names (split once, no seq copy per match)
  if self.className.len > 0:
    if self.cachedParts.len == 0:
      self.cachedParts = self.className.split('.')
    for p in self.cachedParts: yield p

proc classNameParts*(self: SelectorPart): seq[string] =
  if self.className.len == 0:
    return @[]
  if self.cachedParts.len == 0:
    self.cachedParts = self.className.split('.')
  self.cachedParts

proc pseudoKey*(self: SelectorPart): string {.inline.} =
  if self.cachedPseudo.len == 0 and self.pseudoClass.len > 0:
    self.cachedPseudo = ":" & self.pseudoClass
  self.cachedPseudo

proc `$`*(self: SelectorPart): string =
  var sb = ""
  if self.id.len > 0: sb.add("#" & self.id)
  if self.nodeName.len > 0: sb.add(self.nodeName)
  if self.className.len > 0: sb.add("." & self.className)
  if self.pseudoClass.len > 0: sb.add(":" & self.pseudoClass)
  sb
