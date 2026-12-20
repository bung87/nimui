## Compile-time backend configuration loader scanning property files and setting system defines.

import std/macros
import std/[strutils, tables, os]
import ../util/defines
import ../util/properties
import ./macro_helpers

proc loadBackendProperties*(searchDirs: openArray[string] = ["src", "assets", "."]): Properties =
  result = newProperties()
  let entries = scanClassPath(".", proc(fullPath, base: string): bool = false, extensions = ["properties"])
  for e in entries:
    let fileName = extractFilename(e.path)
    if fileName.startsWith("haxeui-") or fileName.startsWith("backend-"):
      let props = newProperties()
      props.fromFile(e.path)
      result.addAll(props)

macro processBackend*(): untyped =
  ## Macro executed at startup wiring backend properties and compiler defines into the runtime.
  result = newStmtList()
  result.add newCall(bindSym("populate"))
