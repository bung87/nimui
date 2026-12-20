## CSS rule associating a Selector with processed style Directives.

import std/[tables, strutils]
import ../../core/component_base
import ../value
import ../value_tools
import ./directive
import ./selector_part
import ./selector

type
  DirectiveMap* = object
    ## insertion ordered map with O(1) delete (OrderedTable.del rebuilds the whole table, which made css parsing quadratic)
    keys: seq[string]
    vals: seq[Directive]      # nil = deleted
    index: Table[string, int]

proc hasKey*(m: DirectiveMap, key: string): bool {.inline.} = m.index.hasKey(key)
proc len*(m: DirectiveMap): int {.inline.} = m.index.len
proc `[]`*(m: DirectiveMap, key: string): Directive = m.vals[m.index[key]]
proc `[]=`*(m: var DirectiveMap, key: string, d: Directive) =
  let i = m.index.getOrDefault(key, -1)
  if i >= 0: m.vals[i] = d
  else:
    m.index[key] = m.vals.len
    m.keys.add(key)
    m.vals.add(d)
proc del*(m: var DirectiveMap, key: string) =
  let i = m.index.getOrDefault(key, -1)
  if i >= 0:
    m.vals[i] = nil
    m.index.del(key)
iterator pairs*(m: DirectiveMap): (string, Directive) =
  for i in 0 ..< m.vals.len:
    if not m.vals[i].isNil: yield (m.keys[i], m.vals[i])

type
  RuleBody* = ref object
    ## the declarations of one `{...}` block, shared by every selector of a comma list. Parsed on first use:
    ## a theme has hundreds of rules and a screen matches a few percent of them
    text*: string
    parse*: proc(text: string): seq[Directive] {.nimcall.}   # the css declaration parser (parser.nim imports this module)
    parsed: seq[Directive]
    isParsed: bool

  RuleElement* = ref object
    selector*: Selector
    dirs: DirectiveMap          # built lazily (see `directives`)
    body: RuleBody              # nil when the directives were given up front
    ready: bool
    directiveCount*: int

proc ruleMatch*(c: SelectorPart, d: Component): bool =
  if d.isNil: return false
  if c.nodeName == "*": return true
  if c.id.len > 0 and c.id != d.id: return false

  if c.nodeName.len > 0 and c.nodeName != d.nodeName:
    return false

  if c.className.len > 0:
    for p in c.classParts():
      if not d.hasClass(p): return false

  if c.pseudoClass.len > 0:
    if not d.hasClass(c.pseudoKey): return false

  if not c.parent.isNil:
    if c.direct:
      let p = d.parentComponent
      if p.isNil or not ruleMatch(c.parent, p):
        return false
    else:
      var p = d.parentComponent
      var matched = false
      while not p.isNil:
        if ruleMatch(c.parent, p):
          matched = true
          break
        p = p.parentComponent
      if not matched: return false

  true

proc processDirective*(self: RuleElement, d: Directive)

proc processComposite(self: RuleElement, d: Directive, parts: seq[string], duplicate: bool = false) =
  for p in parts:
    self.dirs.del(p)

  case d.value.kind
  of vkConstant, vkColor:
    if not duplicate:
      self.dirs[parts[0]] = newDirective(parts[0], d.value)
    else:
      for p in parts: self.dirs[p] = newDirective(p, d.value)
  of vkDimension, vkNumber, vkCall:
    for p in parts: self.dirs[p] = newDirective(p, d.value)
  of vkComposite:
    var n = 0
    for p in parts:
      if n < d.value.compList.len:
        let nd = newDirective(p, d.value.compList[n])
        self.processDirective(nd)   # Haxe: nested expansion (border-size -> per-side sizes)
        self.dirs[p] = nd
      inc n
  of vkNone:
    for p in parts:
      let nd = newDirective(p, d.value)
      self.processDirective(nd)
      self.dirs[p] = nd
  else:
    discard

proc processDirective*(self: RuleElement, d: Directive) =
  case d.directive
  of "padding":
    let vl = composite(d.value)
    if vl.len == 4 or vl.len == 1 or vl.len == 0:
      self.processComposite(d, @["padding-top", "padding-left", "padding-right", "padding-bottom"])
    elif vl.len == 2:
      self.processComposite(newDirective("", vl[0]), @["padding-top", "padding-bottom"])
      self.processComposite(newDirective("", vl[1]), @["padding-left", "padding-right"])
  of "margin":
    let vl = composite(d.value)
    if vl.len == 4 or vl.len == 1:
      self.processComposite(d, @["margin-top", "margin-left", "margin-right", "margin-bottom"])
    elif vl.len == 2:
      self.processComposite(newDirective("", vl[0]), @["margin-top", "margin-bottom"])
      self.processComposite(newDirective("", vl[1]), @["margin-left", "margin-right"])
  of "background-position":
    self.processComposite(d, @["background-position-x", "background-position-y"])
  of "spacing":
    self.processComposite(d, @["horizontal-spacing", "vertical-spacing"])
  of "background":
    self.processComposite(d, @["background-color", "background-color-end", "background-gradient-style"])
  of "border":
    self.processComposite(d, @["border-size", "border-style", "border-color"])
  of "border-top":
    self.processComposite(d, @["border-top-size", "border-style", "border-top-color"])
  of "border-left":
    self.processComposite(d, @["border-left-size", "border-style", "border-left-color"])
  of "border-bottom":
    self.processComposite(d, @["border-bottom-size", "border-style", "border-bottom-color"])
  of "border-right":
    self.processComposite(d, @["border-right-size", "border-style", "border-right-color"])
  of "border-size":
    self.processComposite(d, @["border-top-size", "border-left-size", "border-right-size", "border-bottom-size"])
  of "border-color":
    self.processComposite(d, @["border-top-color", "border-left-color", "border-right-color", "border-bottom-color"], duplicate = true)
  of "background-image-clip":
    self.processComposite(d, @["background-image-clip-top", "background-image-clip-left", "background-image-clip-bottom", "background-image-clip-right"])
  of "background-image-slice":
    self.processComposite(d, @["background-image-slice-top", "background-image-slice-left", "background-image-slice-bottom", "background-image-slice-right"])
  of "animation":
    self.processComposite(d, @["animation-name", "animation-duration", "animation-timing-function", "animation-delay", "animation-iteration-count", "animation-direction", "animation-fill-mode"])
  of "background-size":
    let vl = composite(d.value)
    if vl.len == 1:
      self.processComposite(newDirective("", vl[0]), @["background-width", "background-height"])
    elif vl.len == 2:
      self.processComposite(d, @["background-width", "background-height"])
  else:
    self.dirs[d.directive] = d

proc newRuleElement*(selectorStr: string, directives: seq[Directive]): RuleElement =
  result = RuleElement(
    selector: newSelector(selectorStr),
    dirs: DirectiveMap(),
    ready: true,
    directiveCount: 0
  )
  for d in directives:
    result.processDirective(d)
    inc result.directiveCount

proc newLazyRuleElement*(selectorStr: string, body: RuleBody): RuleElement =
  ## directives are parsed from `body.text` the first time they are needed
  RuleElement(selector: newSelector(selectorStr), body: body, ready: false,
              directiveCount: if body.text.contains(':'): 1 else: 0)

proc ensureDirectives(self: RuleElement) =
  if self.ready: return
  self.ready = true
  if self.body.isNil: return
  if not self.body.isParsed:
    self.body.parsed = self.body.parse(self.body.text)
    self.body.isParsed = true
  self.directiveCount = 0
  for d in self.body.parsed:
    self.processDirective(d)
    inc self.directiveCount

proc directives*(self: RuleElement): var DirectiveMap {.inline.} =
  self.ensureDirectives()
  self.dirs

proc match*(self: RuleElement, d: Component): bool =
  if self.selector.parts.len == 0: return false
  ruleMatch(self.selector.parts[^1], d)
