## Collection of parsed CSS rules, media queries, keyframe sequences, and styling queries.

import ./elements/selector_part
import std/[tables, algorithm]
import ../core/component_base
import ./elements/import_element
import ./elements/rule_element
import ./elements/selector
import ./elements/directive
import ./elements/animation_key_frames
import ./elements/media_query
import ./style
import ./style_applier

type
  StyleSheet* = ref object of RootObj
    name*: string
    rules*: seq[RuleElement]
    imports*: seq[ImportElement]
    mediaQueries*: seq[MediaQuery]
    animations*: Table[string, AnimationKeyFrames]
    parsedCssHashes*: seq[string]
    # rule index (built lazily): candidate rules for a component by the id / class / node name of the rule's last selector part
    indexedCount: int
    byId: Table[string, seq[int]]
    byClass: Table[string, seq[int]]
    byNode: Table[string, seq[int]]
    universal: seq[int]

proc newStyleSheet*(): StyleSheet =
  StyleSheet(
    rules: @[],
    imports: @[],
    mediaQueries: @[],
    animations: initTable[string, AnimationKeyFrames](),
    parsedCssHashes: @[]
  )

proc addImport*(self: StyleSheet, el: ImportElement) {.inline.} =
  self.imports.add(el)

proc addRule*(self: StyleSheet, el: RuleElement) =
  if el.directiveCount > 0:
    self.rules.add(el)
    self.indexedCount = -1

proc addMediaQuery*(self: StyleSheet, el: MediaQuery) {.inline.} =
  self.mediaQueries.add(el)

proc addAnimation*(self: StyleSheet, el: AnimationKeyFrames) {.inline.} =
  self.animations[el.id] = el

proc findRule*(self: StyleSheet, selector: string): RuleElement =
  for r in self.rules:
    if $r.selector == selector:
      return r
  nil

proc findMatchingRules*(self: StyleSheet, selector: string): seq[RuleElement] =
  result = @[]
  for r in self.rules:
    if $r.selector == selector:
      result.add(r)

proc removeRule*(self: StyleSheet, selector: string) =
  let r = self.findRule(selector)
  if not r.isNil:
    let idx = self.rules.find(r)
    if idx != -1:
      self.rules.delete(idx)
      self.indexedCount = -1

proc clear*(self: StyleSheet) =
  self.rules.setLen(0)
  self.indexedCount = -1
  self.imports.setLen(0)
  self.mediaQueries.setLen(0)
  self.animations.clear()
  self.parsedCssHashes.setLen(0)

proc merge*(self: StyleSheet, other: StyleSheet) =
  if other.isNil: return
  self.imports.add(other.imports)
  self.rules.add(other.rules)
  self.indexedCount = -1
  self.mediaQueries.add(other.mediaQueries)
  for k, v in other.animations:
    self.animations[k] = v

proc rebuildIndex(self: StyleSheet) =
  self.byId.clear(); self.byClass.clear(); self.byNode.clear(); self.universal.setLen(0)
  for i, r in self.rules:
    if r.selector.parts.len == 0: continue
    let p = r.selector.parts[^1]
    if p.nodeName == "*": self.universal.add(i)
    elif p.id.len > 0: self.byId.mgetOrPut(p.id, @[]).add(i)
    elif p.className.len > 0:
      for first in p.classParts(): (self.byClass.mgetOrPut(first, @[]).add(i); break)
    elif p.nodeName.len > 0: self.byNode.mgetOrPut(p.nodeName, @[]).add(i)
    elif p.pseudoClass.len > 0: self.byClass.mgetOrPut(p.pseudoKey, @[]).add(i)
    else: self.universal.add(i)
  self.indexedCount = self.rules.len

proc buildStyleFor*(self: StyleSheet, c: Component, baseStyle: Style = nil): Style =
  result = if baseStyle.isNil: newStyle() else: baseStyle
  if self.indexedCount != self.rules.len: self.rebuildIndex()
  # candidates keep the rule order of the sheet (later rules win)
  var cand: seq[int] = @[]
  cand.add(self.universal)
  if self.byNode.len > 0 and self.byNode.hasKey(c.nodeName): cand.add(self.byNode[c.nodeName])
  if c.id.len > 0 and self.byId.hasKey(c.id): cand.add(self.byId[c.id])
  for cls in c.classes:
    if self.byClass.hasKey(cls): cand.add(self.byClass[cls])
  if cand.len > 1: cand.sort()
  var last = -1
  for idx in cand:
    if idx == last: continue
    last = idx
    let r = self.rules[idx]
    if r.match(c):
      for _, d in r.directives:
        result.applyDirective(d)

proc buildStyleForLinear*(self: StyleSheet, c: Component, baseStyle: Style = nil): Style =
  ## reference implementation without the rule index (used by tools/test_style_index.nim)
  result = if baseStyle.isNil: newStyle() else: baseStyle
  for r in self.rules:
    if r.match(c):
      for _, d in r.directives:
        result.applyDirective(d)
