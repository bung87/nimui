## Compile-time macro loading native.*.xml descriptors and populating Toolkit.nativeConfig.

import std/macros
import std/[os, strutils]
import ../parsers/config/config_parser
import ../util/generic_config
import ./macro_helpers

proc loadNativeConfigs*(searchDirs: openArray[string] = ["src", "assets", "."]): seq[GenericConfig] =
  result = @[]
  let entries = scanClassPath(".", proc(fullPath, base: string): bool = false, extensions = ["xml"])
  let parser = ConfigParser()
  for e in entries:
    let fName = extractFilename(e.path)
    if fName.startsWith("native."):
      try:
        let content = readFile(e.path)
        let cfg = parser.parse(content)
        result.add(cfg)
      except Exception: discard

macro processNative*(): untyped =
  ## Synthesizes compile-time native configuration trees into AST assignments.
  result = newStmtList()
  let configs = loadNativeConfigs()
  for cfg in configs:
    let ast = buildGenericConfigAst(cfg, ident("nativeConfig"))
    result.add(ast)
