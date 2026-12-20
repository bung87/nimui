## Formats template localization tags ({{key}}) into runtime lookup expressions.

import std/strutils

proc stringToLanguageExpression*(s: string, localeManager: string = "LocaleManager"): string =
  var parts: seq[string] = @[]
  var beforePos = 0
  var n1 = s.find("{{")

  while n1 != -1:
    let before = s[beforePos ..< n1]
    if before.len > 0:
      parts.add("'" & before & "'")

    let n2 = s.find("}}", n1)
    if n2 == -1: break
    let code = s[n1 + 2 ..< n2]
    let subParts = code.split(',')

    var callStr = localeManager & ".instance.lookupString('" & subParts[0].strip() & "'"
    if subParts.len > 1:
      callStr.add(", ")
      callStr.add(subParts[1 .. ^1].join(", "))
    callStr.add(")")
    parts.add(callStr)

    beforePos = n2 + 2
    n1 = s.find("{{", beforePos)

  if beforePos < s.len:
    parts.add("'" & s[beforePos .. ^1] & "'")

  parts.join(" + ")
