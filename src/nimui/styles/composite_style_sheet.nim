## Composite stylesheet registry merging multiple component and user stylesheets.

import ./parser
import std/[tables, strutils]
import ../core/component_base
import ./style
import ./style_sheet
import ./elements/rule_element
import ./elements/animation_key_frames

type
  CompositeStyleSheet* = ref object
    styleSheets*: seq[StyleSheet]
    cachedAnimations: Table[string, AnimationKeyFrames]
    matchingRuleCache: Table[string, seq[RuleElement]]
    styleCache: Table[int, Style]      # style per (type, id, classes) of a component and its ancestors: what rule matching depends on
    styleCacheStamp: int

var styleScale* = 1.0   ## UI scale of CSS pixels (1.0 = logical pixels; the SDL backend sets it from the display scale)

proc setStyleScale*(scale: float) =
  ## Global scale applied to every `px` value of stylesheets, theme variables, inline styles and XML dimensions.
  ## Call before a theme is applied (the SDL backend does it at start-up and when the window changes display).
  if scale > 0: styleScale = scale

proc uiScale*(): float {.inline.} = styleScale
proc px*(v: float): float {.inline.} = v * styleScale   ## logical -> scaled pixels, for sizes you set from code

proc scaledCssValue*(value: string): string =
  ## Scale a single CSS value such as "1px" or "13px".
  let trimmed = value.strip()
  if styleScale == 1.0 or not trimmed.endsWith("px"): return value
  try:
    return $(parseFloat(trimmed[0 ..< trimmed.len - 2]) * styleScale) & "px"
  except ValueError:
    return value

proc scaleCssPx*(css: string): string =
  ## Scale every numeric `px` value in a stylesheet. Percentages, colors, selectors, urls and unitless numbers
  ## are untouched.
  if styleScale == 1.0: return css
  var i = 0
  while i < css.len:
    let c = css[i]
    let atValueStart = i == 0 or css[i - 1] notin {'0'..'9', '.', 'a'..'z', 'A'..'Z', '_'}
    if (c in {'0'..'9', '.'} and atValueStart) or
       (c == '-' and atValueStart and i + 1 < css.len and css[i + 1] in {'0'..'9', '.'}):
      let start = i
      if c == '-': inc i
      while i < css.len and css[i] in {'0'..'9', '.'}: inc i
      let numberEnd = i
      if i + 1 < css.len and css[i] == 'p' and css[i + 1] == 'x':
        try:
          result.add $(parseFloat(css[start ..< numberEnd]) * styleScale)
        except ValueError:
          result.add css[start ..< numberEnd]
        result.add "px"
        i += 2
      else:
        result.add css[start ..< numberEnd]
    else:
      result.add c
      inc i

proc newCompositeStyleSheet*(): CompositeStyleSheet =
  CompositeStyleSheet(
    styleSheets: @[],
    cachedAnimations: initTable[string, AnimationKeyFrames](),
    matchingRuleCache: initTable[string, seq[RuleElement]]()
  )

proc addStyleSheet*(self: CompositeStyleSheet, sheet: StyleSheet) =
  self.styleSheets.add(sheet)
  self.cachedAnimations.clear()
  self.matchingRuleCache.clear()
  self.styleCache.clear()

proc removeStyleSheet*(self: CompositeStyleSheet, sheet: StyleSheet) =
  let idx = self.styleSheets.find(sheet)
  if idx != -1:
    self.styleSheets.delete(idx)
    self.cachedAnimations.clear()
    self.matchingRuleCache.clear()
    self.styleCache.clear()

proc animations*(self: CompositeStyleSheet): Table[string, AnimationKeyFrames] =
  if self.cachedAnimations.len > 0:
    return self.cachedAnimations
  for s in self.styleSheets:
    for k, v in s.animations:
      self.cachedAnimations[k] = v
  self.cachedAnimations

proc findAnimation*(self: CompositeStyleSheet, id: string): AnimationKeyFrames =
  let anims = self.animations()
  anims.getOrDefault(id)

proc parse*(self: CompositeStyleSheet, css: string, styleSheetName: string = "default") =
  var targetSheet: StyleSheet = nil
  for s in self.styleSheets:
    if s.name == styleSheetName:
      targetSheet = s
      break

  if targetSheet.isNil:
    targetSheet = newStyleSheet()
    targetSheet.name = styleSheetName
    self.addStyleSheet(targetSheet)

  targetSheet.parse(scaleCssPx(css))
  self.cachedAnimations.clear()
  self.matchingRuleCache.clear()
  self.styleCache.clear()

proc findMatchingRules*(self: CompositeStyleSheet, selector: string, useCache: bool = true): seq[RuleElement] =
  if useCache and self.matchingRuleCache.hasKey(selector):
    return self.matchingRuleCache[selector]
  result = @[]
  for s in self.styleSheets:
    result.add(s.findMatchingRules(selector))
  if useCache and result.len > 0:
    self.matchingRuleCache[selector] = result

var chainIds = initTable[string, int]()   # interned (parent chain, type, id, classes) -> small int; ids are never reused
proc chainId(c: Component): int =
  ## identifies everything selector matching can look at: this component and its ancestors (type, id, classes).
  ## Cached on the component and re-validated by plain comparisons (a string key of the whole ancestor chain was
  ## the biggest allocator of a view switch: Nim strings are arrays of numbers on the JS target)
  let pid = if c.parentComponent.isNil: 0 else: chainId(c.parentComponent)
  if c.skChain != 0 and c.skParent == pid and c.skId == c.id and c.skClasses == c.classes:
    return c.skChain
  var seg = $pid & ">" & c.nodeName
  if c.id.len > 0: seg.add '#'; seg.add c.id
  for cls in c.classes: seg.add '.'; seg.add cls
  var n = chainIds.getOrDefault(seg)
  if n == 0:
    n = chainIds.len + 1
    chainIds[seg] = n
  c.skChain = n; c.skParent = pid; c.skId = c.id; c.skClasses = c.classes
  n

proc ruleStamp(self: CompositeStyleSheet): int =
  result = self.styleSheets.len
  for i, s in self.styleSheets: result += (i + 1) * 100003 * s.rules.len

proc buildSharedStyleFor*(self: CompositeStyleSheet, c: Component): Style =
  ## Components of the same kind in the same place get the same style (lists of identical renderers, buttons, ...).
  ## The returned object is SHARED with the cache and with every other such component: read it, never change it
  ## (use `clone` first). A Style has ~70 optional fields, so not copying it is a big saving.
  let stamp = self.ruleStamp()
  if stamp != self.styleCacheStamp:
    self.styleCache = default(Table[int, Style])   # (Table.clear() deep-copies a default into every slot on the JS target)
    self.styleCacheStamp = stamp
  let key = chainId(c)
  let cached = self.styleCache.getOrDefault(key)      # one hash of the (long) key instead of two
  if not cached.isNil: return cached
  result = newStyle()
  for s in self.styleSheets:
    result = s.buildStyleFor(c, result)
  if self.styleCache.len > 12000: self.styleCache = default(Table[int, Style])
  self.styleCache[key] = result

proc buildStyleFor*(self: CompositeStyleSheet, c: Component): Style =
  ## a private copy that the caller may change
  self.buildSharedStyleFor(c).clone()

proc clear*(self: CompositeStyleSheet, styleSheetName: string = "") =
  if styleSheetName.len == 0:
    self.styleSheets.setLen(0)
  else:
    for s in self.styleSheets:
      if s.name == styleSheetName:
        s.clear()
  self.cachedAnimations.clear()
  self.matchingRuleCache.clear()
  self.styleCache.clear()
