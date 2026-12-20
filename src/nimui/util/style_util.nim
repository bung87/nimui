## Conversion between CSS kebab-case and camelCase identifier formats.

import std/strutils

proc stylePropertyToComponentProperty*(property: string): string =
  ## Converts kebab-case to camelCase (e.g., "background-color" -> "backgroundColor").
  result = newStringOfCap(property.len)
  var capitalizeNext = false
  for ch in property:
    if ch == '-':
      capitalizeNext = true
    else:
      if capitalizeNext:
        result.add(toUpperAscii(ch))
        capitalizeNext = false
      else:
        result.add(ch)

proc componentPropertyToStyleProperty*(property: string): string =
  ## Converts camelCase to kebab-case (e.g., "backgroundColor" -> "background-color").
  result = newStringOfCap(property.len + 4)
  for ch in property:
    if ch in {'A'..'Z'}:
      result.add('-')
      result.add(toLowerAscii(ch))
    else:
      result.add(ch)

# Backward-compatible aliases
template styleProperty2ComponentProperty*(p: string): string = stylePropertyToComponentProperty(p)
template componentProperty2StyleProperty*(p: string): string = componentPropertyToStyleProperty(p)
