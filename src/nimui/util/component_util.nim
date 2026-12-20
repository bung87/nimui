## Component hierarchy traversal, depth metrics, and multi-target debugging dumps.

import std/strutils
import ../core/component_base

when defined(js):
  # Standard DOM/console declarations for Nim's JavaScript backend
  type Console {.importc.} = ref object
  var console {.importc, nodecl.}: Console
  proc groupCollapsed(c: Console, msg: cstring) {.importcpp: "#.groupCollapsed(@)".}
  proc groupEnd(c: Console) {.importcpp: "#.groupEnd()".}
  proc log(c: Console, msg: cstring) {.importcpp: "#.log(@)".}

proc getDepth*(target: Component): int =
  var count = 0
  var cur = target
  while not cur.parentComponent.isNil:
    cur = cur.parentComponent
    inc count
  count

proc walkComponentTree*(fromComp: Component, cb: proc(depth: int, c: Component) {.closure.}) =
  proc recurse(depth: int, c: Component) =
    if c.isNil: return
    cb(depth, c)
    for child in c.childComponents:
      recurse(depth + 1, child)
  recurse(0, fromComp)

proc dumpComponentTree*(fromComp: Component, verbose: bool = false) =
  when defined(js):
    proc recurseGrouped(c: Component) =
      if c.isNil: return
      var label = c.nodeName
      if c.id.len > 0: label.add("#" & c.id)
      console.groupCollapsed(cstring(label))
      if verbose:
        console.log(cstring("Depth: " & $c.getDepth()))
      for child in c.childComponents:
        recurseGrouped(child)
      console.groupEnd()
    recurseGrouped(fromComp)
  else:
    proc recurseTrace(c: Component, level: int) =
      if c.isNil: return
      var label = repeat("    ", level) & c.nodeName
      if c.id.len > 0: label.add("#" & c.id)
      echo label
      for child in c.childComponents:
        recurseTrace(child, level + 1)
    recurseTrace(fromComp, 0)
