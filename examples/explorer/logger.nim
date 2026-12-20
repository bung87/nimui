## Port of util/Logger.hx: the log pane at the right of the explorer.
import ../../src/nimui/core/component
import ../../src/nimui/util/variant

var logData*: Component = nil

proc log*(s: string) =
  if logData.isNil: return
  logData.behaviours.set("text", toVariant(logData.text & s & "\n"))

proc clear*() =
  if logData.isNil: return
  logData.behaviours.set("text", toVariant(""))

# make `util.Logger.log(...)` / `util.Logger.clear()` callable from XML scripts, like the Haxe class
import ../../src/nimui/scripting/script_runtime
registerScriptFunction("util.Logger.log", proc(a: seq[Variant]): Variant =
  if a.len > 0: log(a[0].toString())
  newVariant())
registerScriptFunction("util.Logger.clear", proc(a: seq[Variant]): Variant =
  clear()
  newVariant())
