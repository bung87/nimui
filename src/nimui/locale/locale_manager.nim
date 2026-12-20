## Central internationalization manager: translations with parameters, language switching, component bindings.
## Port of haxe.ui.locale.LocaleManager. Binding expressions are the ones Haxe's `stringToLanguageExpression`
## produces: literals and `{{id, param, ...}}` lookups, where a param is a number, a quoted string or `component.property`.

import std/[tables, strutils, options, os]
import ../core/component
import ../core/dynamic_hooks
export component
import ../events/event_type
import ../events/ui_event
import ../util/event_map
import ../util/variant
import ./locale_event
import ./locale_string
import ./locale_expression

type
  LocaleEntry = object
    callback: proc(): Variant {.closure.}
    expr: string

  LocaleManager* = ref object
    currentLanguage: string
    localeSet: bool
    autoSetLocale*: bool
    localeMap: Table[string, Table[string, string]]
    localeStringMap: Table[string, Table[string, LocaleString]]
    registered: Table[Component, Table[string, LocaleEntry]]
    events: EventMap

var gLocaleManagerInstance: LocaleManager = nil

proc translateTo*(self: LocaleManager, lang, id: string, params: varargs[Variant, toVariant]): string
proc refreshAll*(self: LocaleManager)

proc instance*(): LocaleManager =
  if gLocaleManagerInstance.isNil:
    let lm = LocaleManager(
      currentLanguage: "en", autoSetLocale: true,
      localeMap: initTable[string, Table[string, string]](),
      localeStringMap: initTable[string, Table[string, LocaleString]](),
      registered: initTable[Component, Table[string, LocaleEntry]](),
      events: newEventMap())
    gLocaleManagerInstance = lm
    locale_string.gSubLookup = proc(id: string): string = lm.translateTo(lm.currentLanguage, id)
    locale_expression.gExpressionLookup = proc(id: string): string =
      let r = lm.translateTo(lm.currentLanguage, id)
      r
  gLocaleManagerInstance

proc normalize(localeId: string): string = localeId.replace("-", "_")

proc language*(self: LocaleManager): string {.inline.} = self.currentLanguage

proc hasLocale*(self: LocaleManager, localeId: string): bool =
  let id = normalize(localeId)
  if self.localeMap.hasKey(id): return true
  self.localeMap.hasKey(id.split('_')[0])

proc getStrings(self: LocaleManager, localeId: string): Table[string, string] =
  let parts = normalize(localeId).split('_')
  if not self.localeMap.hasKey(parts[0]):
    return self.localeMap.getOrDefault("en", initTable[string, string]())
  self.localeMap[parts[0]]

proc hasString*(self: LocaleManager, id: string): bool =
  self.getStrings(self.currentLanguage).hasKey(id)

proc addStrings*(self: LocaleManager, localeId: string, map: Table[string, string], filename: string = "") =
  let lid = normalize(localeId)
  if not self.localeMap.hasKey(lid): self.localeMap[lid] = initTable[string, string]()
  self.localeStringMap.del(lid)          # invalidate parsed-string cache
  for k, v in map:
    if filename.len > 0 and filename != lid and not k.startsWith(filename):
      self.localeMap[lid][filename & "." & k] = v
    self.localeMap[lid][k] = v

proc translateTo*(self: LocaleManager, lang, id: string, params: varargs[Variant, toVariant]): string =
  let lid = normalize(lang)
  var localeString: LocaleString = nil
  if self.localeStringMap.hasKey(lid) and self.localeStringMap[lid].hasKey(id):
    localeString = self.localeStringMap[lid][id]
  if localeString.isNil:
    let strings = self.getStrings(lid)
    if not strings.hasKey(id): return id
    var value = strings[id]
    var isCompound = false
    if "{{" in value and "}}" in value:
      isCompound = true
      var n1 = value.find("{{")
      while n1 != -1:
        let n2 = value.find("}}", n1)
        if n2 == -1: break
        let before = value[0 ..< n1]
        let part = value[n1 + 2 ..< n2]
        let after = value[n2 + 2 .. ^1]
        value = before & self.translateTo(lid, part, params) & after
        n1 = value.find("{{", n1)
    localeString = newLocaleString()
    localeString.parse(id & "=" & value)
    if not isCompound:
      if not self.localeStringMap.hasKey(lid): self.localeStringMap[lid] = initTable[string, LocaleString]()
      self.localeStringMap[lid][id] = localeString
  localeString.build(params)

proc lookupString*(self: LocaleManager, id: string, params: varargs[Variant, toVariant]): string =
  self.translateTo(self.currentLanguage, id, params)

# ---- bindings -------------------------------------------------------------------------------------

proc bindingRoot(c: Component): Component =
  result = c
  var r = c
  while not r.isNil:
    result = r
    r = r.parentComponent

proc propertyOf(c: Component, prop: string): Variant =
  ## `prop` may be a chain (selectedOption.userData): each step is read from the previous component
  var cur = toVariant(c)
  for seg in prop.split('.'):
    if cur.kind != vkComponent: return newVariant()
    let comp = Component(cur.compRef)
    var found = false
    if not dynamicGetHook.isNil:
      let v = dynamicGetHook(comp, seg, found)
      if found:
        cur = v
        continue
    if seg == "text": cur = toVariant(comp.text)
    elif comp.behaviours.isRegistered(seg): cur = comp.behaviours.get(seg)
    else: return newVariant()
  cur

proc evalParam(comp: Component, raw: string): Variant =
  let s = raw.strip()
  if s.len == 0: return newVariant()
  if (s[0] == '\'' and s[^1] == '\'') or (s[0] == '"' and s[^1] == '"') and s.len >= 2:
    return toVariant(s[1 ..< s.len - 1])
  try:
    if '.' notin s: return toVariant(parseInt(s))
  except ValueError: discard
  try: return toVariant(parseFloat(s)) except ValueError: discard
  let dot = s.find('.')
  if dot > 0 and not comp.isNil:
    let name = s[0 ..< dot]
    let prop = s[dot + 1 .. ^1]
    let root = bindingRoot(comp)
    var target: Component = nil
    if root.id == name: target = root
    else: target = findComponent[Component](root, name)
    if not target.isNil: return propertyOf(target, prop)
  toVariant(s)

proc evaluateTemplate(self: LocaleManager, comp: Component, tpl: string): string =
  var pos = 0
  while true:
    let n1 = tpl.find("{{", pos)
    if n1 == -1: break
    let n2 = tpl.find("}}", n1)
    if n2 == -1: break
    result.add tpl[pos ..< n1]
    let code = tpl[n1 + 2 ..< n2]
    let parts = code.split(',')
    var params: seq[Variant]
    for i in 1 ..< parts.len: params.add evalParam(comp, parts[i])
    result.add self.lookupString(parts[0].strip(), params)
    pos = n2 + 2
  result.add tpl[pos .. ^1]

proc setProp(comp: Component, prop: string, value: Variant) =
  if prop == "text": comp.text = value.toString()
  elif comp.behaviours.isRegistered(prop): comp.behaviours.set(prop, value)

proc refreshFor*(self: LocaleManager, component: Component) =
  if component.isNil or component.isDisposed: return
  if not component.isReady:
    var l: proc(e: UIEvent) {.closure.}
    l = proc(e: UIEvent) =
      component.unregisterEvent(EventReady, l)
      self.refreshFor(component)
    component.registerEvent(EventReady, l)
    return
  if not self.registered.hasKey(component): return
  for prop, entry in self.registered[component]:
    if not entry.callback.isNil: setProp(component, prop, entry.callback())
    elif entry.expr.len > 0: setProp(component, prop, toVariant(self.evaluateTemplate(component, entry.expr)))

proc refreshAll*(self: LocaleManager) =
  var comps: seq[Component]
  for c in self.registered.keys: comps.add c
  for c in comps: self.refreshFor(c)

proc registerComponent*(self: LocaleManager, component: Component, prop: string,
                        callback: proc(): Variant {.closure.} = nil, expr: string = "") =
  if callback.isNil and expr.len == 0: return
  if not self.registered.hasKey(component): self.registered[component] = initTable[string, LocaleEntry]()
  self.registered[component][prop] = LocaleEntry(callback: callback, expr: expr)
  self.refreshFor(component)

proc registerComponent*(self: LocaleManager, component: Component, prop, stringId: string) =
  ## macro-generated bindings (`text="{{id}}"` resolved at compile time)
  self.registerComponent(component, prop, nil, "{{" & stringId & "}}")

proc unregisterComponent*(self: LocaleManager, component: Component) =
  self.registered.del(component)

proc findBindingExpr*(self: LocaleManager, component: Component, prop: string): string =
  if self.registered.hasKey(component) and self.registered[component].hasKey(prop):
    return self.registered[component][prop].expr

proc cloneForComponent*(self: LocaleManager, src, dst: Component) =
  if not self.registered.hasKey(src): return
  var entries: seq[(string, LocaleEntry)]
  for k, v in self.registered[src]: entries.add (k, v)
  for (k, v) in entries: self.registerComponent(dst, k, v.callback, v.expr)

# ---- language ------------------------------------------------------------------------------------

proc applyLocale(self: LocaleManager) =
  self.localeStringMap.clear()
  self.refreshAll()
  self.events.invoke(EventLocaleChanged, newUIEvent("localeChanged"))

proc `language=`*(self: LocaleManager, lang: string) =
  if lang.len == 0 or self.currentLanguage == lang: return
  self.localeSet = true
  self.currentLanguage = lang
  self.applyLocale()

proc init*(self: LocaleManager) =
  ## auto-detects the system locale (LANG) as Haxe does, only when strings exist for it
  if self.localeSet or not self.autoSetLocale: return
  let sys = getEnv("LANG").split('.')[0]
  if sys.len > 0 and sys != "C" and sys != "POSIX" and self.hasLocale(sys):
    self.currentLanguage = sys
    self.applyLocale()

proc registerEvent*(self: LocaleManager, t: EventType[UIEvent], listener: proc(e: UIEvent) {.closure.}, priority: int = 0) =
  discard self.events.add(t, listener, priority)
proc hasEvent*(self: LocaleManager, t: EventType[UIEvent], listener: proc(e: UIEvent) {.closure.}): bool =
  self.events.has(t, listener)
proc unregisterEvent*(self: LocaleManager, t: EventType[UIEvent], listener: proc(e: UIEvent) {.closure.}) =
  discard self.events.remove(t, listener)

proc stringToTranslation*(self: LocaleManager, s: string): string =
  ## translation unattached to a component (params must be literals)
  self.evaluateTemplate(nil, s)

# ---- legacy helpers (kept for callers/toolkit init) ----------------------------------------------------

proc localizeText*(text: string): string =
  ## `{{key}}` placeholders in text set from code
  if "{{" in text and "}}" in text: instance().stringToTranslation(text) else: text

proc loadPropertiesStrings*(lang, content: string) =
  var t = initTable[string, string]()
  for raw in content.splitLines():
    let line = raw.strip()
    if line.len == 0 or line[0] in {'#', '!'}: continue
    let i = line.find('=')
    if i <= 0: continue
    t[line[0 ..< i].strip()] = line[i + 1 .. ^1].strip()
  instance().addStrings(lang, t)
