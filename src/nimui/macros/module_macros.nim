## Module processor scanning module.xml descriptors, loading assets, registering components,
## setting up themes, and binding custom validators and directives.

import std/[strutils, os, tables, re, algorithm]
import ../parsers/modules/module
import ../parsers/modules/module_parser
import ../core/component_class_map
import ../themes/theme_manager
import ../layouts/layout_factory
import ./layout_macros
import ./macro_helpers

var gModules: seq[Module] = @[]
var gModulesLoaded = false

proc fixPattern(pattern: string): string =
  var p = pattern.replace(".*", "\0")
  p = p.replace(".", "\\.")
  p = p.replace("\0", ".*")
  if p.startsWith("*"):
    p = ".*" & p[1 .. ^1]
  p

proc isInPatterns(s: string, patterns: openArray[string]): bool =
  if patterns.len == 0: return false
  for pat in patterns:
    try:
      let fixed = fixPattern(pat)
      let regex = re("(?i)" & fixed)
      if s.contains(regex): return true
    except Exception: discard
  false

proc loadModules*(searchPaths: openArray[string] = ["src", "assets", "."]): seq[Module] =
  if gModulesLoaded: return gModules
  gModulesLoaded = true

  let parser = newModuleParser()
  var entries: seq[ClassPathEntry] = @[]
  for p in searchPaths:
    let found = scanClassPath(p, proc(fullPath, base: string): bool = false, extensions = ["xml"])
    for e in found:
      if extractFilename(e.path).startsWith("module."):
        entries.add(e)

  for e in entries:
    try:
      let content = readFile(e.path)
      let m = parser.parse(content)
      m.rootPath = parentDir(e.path)
      m.classPath = e.base
      gModules.add(m)
    except Exception: discard

  # Sort by priority ascending
  gModules.sort(proc(a, b: Module): int = cmp(a.priority, b.priority))
  gModules

proc registerDirectionalAliases*(baseName, fullClass: string) =
  ## Registers directional prefixes (hslider, vslider, horizontalslider, verticalslider).
  let lowerBase = baseName.toLowerAscii()
  register(lowerBase, fullClass)
  register("horizontal" & lowerBase, fullClass)
  register("vertical" & lowerBase, fullClass)
  register("h" & lowerBase, fullClass)
  register("v" & lowerBase, fullClass)

proc processModules*(modules: seq[Module]) =
  for m in modules:
    # Register Themes
    for name, t in m.themeEntries:
      let theme = theme_manager.instance().getTheme(name)
      if t.parent.len > 0:
        theme.parent = t.parent
      for s in t.styles:
        theme_manager.instance().addStyleResource(name, s.resource, s.priority, s.styleData)
      for img in t.images:
        theme_manager.instance().addImageResource(name, img.id, img.resource, img.priority)

    # Register Components
    for c in m.componentEntries:
      let alias = c.className.toLowerAscii()
      register(alias, c.className)

    # Register Layout Aliases
    for l in m.layoutEntries:
      for alias in buildLayoutAliases(l.className):
        register(alias, proc(): Layout = newDefaultLayout())
