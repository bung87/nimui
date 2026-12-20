## Compile-time layout alias generator registering kebab-case, space-separated,
## and directional permutations in LayoutFactory.

import std/[strutils, sequtils, algorithm]
import ../util/string_util
import ../layouts/layout_factory

proc buildLayoutAliases*(fullPath: string): seq[string] =
  result = @[]
  var name = fullPath.split('.')[^1]
  name = name.replace("Layout", "").strip()
  if name.len == 0: return

  result.add(name)
  let parts = splitOnCapitals(name, toLower = false)
  if parts.len > 1:
    let lowerParts = parts.mapIt(it.toLowerAscii())
    let aliasKebab = lowerParts.join("-")
    let aliasSpace = lowerParts.join(" ")
    result.add(aliasKebab)
    result.add(aliasSpace)

    var rev = lowerParts
    rev.reverse()
    result.add(rev.join("-"))
    result.add(rev.join(" "))

    # "VerticalGrid" aliases to "grid"
    if lowerParts[^1] == "vertical":
      let chopped = lowerParts[0 .. ^2]
      result.add(chopped.join("-"))
      result.add(chopped.join(" "))
    elif lowerParts[0] == "vertical":
      let chopped = lowerParts[1 .. ^1]
      result.add(chopped.join("-"))
      result.add(chopped.join(" "))

proc registerLayoutAliases*(fullPath: string, creator: LayoutCreator) =
  for alias in buildLayoutAliases(fullPath):
    register(alias, creator)
