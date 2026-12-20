## Global registry of <property name=".." value=".."/> entries from module.xml
## (Haxe: Toolkit.properties / ModuleMacros.properties). Keys are lower-case fully qualified names.
import std/[tables, strutils]

var gModuleProperties = initTable[string, string]()

proc setModuleProperty*(name, value: string) = gModuleProperties[name.toLowerAscii()] = value
proc hasModuleProperty*(name: string): bool = gModuleProperties.hasKey(name.toLowerAscii())
proc moduleProperty*(name: string, default = ""): string =
  gModuleProperties.getOrDefault(name.toLowerAscii(), default)

iterator moduleProperties*(prefix: string): (string, string) =
  ## yields (propertyName, value) for every entry under `prefix.`
  let p = prefix.toLowerAscii() & "."
  for k, v in gModuleProperties:
    if k.startsWith(p) and k.find('.', p.len) < 0: yield (k[p.len .. ^1], v)
