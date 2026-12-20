## CSS stylesheet text parser processing rules, directives, @import, and @keyframes.

import ../util/log
import std/[strutils, tables]
import ./elements/directive
import ./elements/directive_extension
import ./elements/import_element
import ./elements/animation_key_frame
import ./elements/animation_key_frames
import ./elements/rule_element
import ./elements/media_query
import ./value_tools
import ./style_sheet
import ./css_vars

type
  Parser* = ref object

proc newParser*(): Parser = Parser()

proc stripComments(s: string): string =
  result = ""
  var i = 0
  while i < s.len:
    if i + 1 < s.len and s[i] == '/' and s[i + 1] == '*':
      i += 2
      while i + 1 < s.len and not (s[i] == '*' and s[i + 1] == '/'):
        inc i
      i += 2
    else:
      result.add(s[i])
      inc i

proc parseDirective(line: string): Directive =
  let clean = line.strip()
  if clean.len == 0: return nil
  let colon = clean.find(':')
  if colon != -1:
    let dir = clean[0 ..< colon].strip()
    let val = clean[colon + 1 .. ^1].strip()
    if dir.len > 0 and val.len > 0:
      return newDirective(dir, parse(val))
  elif clean.startsWith("."):
    return newDirectiveExtension(clean)
  newDirective("", parse(clean), defective = true)

proc parseDirectives*(content: string): seq[Directive] =
  result = @[]
  for part in content.split(';'):
    let d = parseDirective(part)
    if not d.isNil:
      result.add(d)

proc substituteVars(src: string): string =
  ## Replace $name tokens (ended by space ; newline or comma) with theme variable values.
  ## One pass over the text (the old version rebuilt the whole stylesheet for every variable).
  result = newStringOfCap(src.len + 256)
  var copied = 0                       # src[0 ..< copied] is already in result
  var n1 = src.find('$')
  while n1 != -1:
    var n2 = n1
    while n2 <= src.len - 1:
      let c = src[n2]
      if c in {' ', ';', '\n', ',', '\r', '\t'}: break
      inc n2
    if n2 != src.len - 1:
      let key = src[n1 + 1 ..< n2]
      if currentThemeVars.hasKey(key):
        result.add(src[copied ..< n1])
        result.add(currentThemeVars[key])
        copied = n2
      else:
        logWarn "WARNING: css variable '" & key & "' not defined"
    n1 = src.find('$', max(n2, n1 + 1))
  result.add(src[copied .. ^1])

proc parse*(self: Parser, sourceCss: string): StyleSheet =
  result = newStyleSheet()
  let source = substituteVars(stripComments(sourceCss))
  var pos = 0

  while pos < source.len:
    let nextPos = pos
    if source[pos] in {' ', '\t', '\r', '\n'}:
      inc pos
      continue

    if source.continuesWith("@import", pos):
      let semi = source.find(';', pos)
      if semi != -1:
        let urlPart = source[pos + 7 ..< semi].replace("\"", "").replace("'", "").strip()
        result.addImport(newImportElement(urlPart))
        pos = semi + 1
        continue

    let openBrace = source.find('{', pos)
    if openBrace == -1: break

    var depth = 1
    var closeBrace = openBrace + 1
    while closeBrace < source.len and depth > 0:
      if source[closeBrace] == '{': inc depth
      elif source[closeBrace] == '}': dec depth
      inc closeBrace
    dec closeBrace

    let header = source[pos ..< openBrace].strip()
    let body = source[openBrace + 1 ..< closeBrace].strip()
    pos = closeBrace + 1

    if header.startsWith("@keyframes"):
      let name = header[10 .. ^1].strip()
      var keyframes: seq[AnimationKeyFrame] = @[]
      var innerParser = newParser()
      let subSheet = innerParser.parse(body)
      for r in subSheet.rules:
        let kf = newAnimationKeyFrame()
        kf.time = parse(r.selector.parts[0].nodeName)
        for _, d in r.directives:
          kf.directives.add(d)
        keyframes.add(kf)
      result.addAnimation(newAnimationKeyFrames(name, keyframes))
    elif header.startsWith("@media"):
      let mqDirectives = parseDirectives(header[6 .. ^1].replace("(", "").replace(")", ""))
      let mqSheet = self.parse(body)
      result.addMediaQuery(newMediaQuery(mqDirectives, mqSheet))
    else:
      let ruleBody = RuleBody(text: body, parse: parseDirectives)   # parsed lazily, shared by the selectors of a list
      for singleSel in header.split(','):
        let cleanSel = singleSel.strip()
        if cleanSel.len > 0:
          result.addRule(newLazyRuleElement(cleanSel, ruleBody))

when defined(js):
  proc cssKeyJs(s: string): cstring {.importjs: "(function(a){var h=0x811c9dc5|0,g=0x1b873593|0;for(var i=0;i<a.length;i++){var c=a[i]&255;h=Math.imul(h^c,16777619);g=(Math.imul(g^c,0x85ebca6b)+i)|0;}return h+'.'+g;})(#)".}
    ## two 32-bit hashes (uint64 maths is BigInt on the JS target)

proc cssKey(s: string): string =
  ## hash of the text; only used to skip re-parsing identical CSS
  when defined(js):
    $cssKeyJs(s) & ":" & $s.len
  else:
    var h = 0xcbf29ce484222325'u64     # FNV-1a, 64 bit
    for ch in s:
      h = (h xor uint64(ord(ch))) * 0x100000001b3'u64
    $h & ":" & $s.len

proc parse*(self: StyleSheet, css: string) =
  let clean = css.strip()
  if clean.len == 0: return

  let hash = cssKey(clean)
  if hash in self.parsedCssHashes:
    return

  let parser = newParser()
  let parsed = parser.parse(clean)
  self.merge(parsed)
  self.parsedCssHashes.add(hash)

