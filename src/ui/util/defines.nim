## Compile-time and runtime target feature definitions.

import std/tables

var gDefinesMap: Table[string, string] = initTable[string, string]()
var gDefinesInitialized = false

proc populate*() =
  if gDefinesInitialized: return
  gDefinesInitialized = true

  when defined(windows):
    gDefinesMap["windows"] = "1"
    gDefinesMap["target"] = "windows"
  elif defined(macosx):
    gDefinesMap["mac"] = "1"
    gDefinesMap["target"] = "mac"
  elif defined(linux):
    gDefinesMap["linux"] = "1"
    gDefinesMap["target"] = "linux"
  elif defined(android):
    gDefinesMap["android"] = "1"
    gDefinesMap["mobile"] = "1"
    gDefinesMap["target"] = "android"
  elif defined(ios):
    gDefinesMap["ios"] = "1"
    gDefinesMap["mobile"] = "1"
    gDefinesMap["target"] = "ios"
  elif defined(js):
    gDefinesMap["js"] = "1"
    gDefinesMap["web"] = "1"
    gDefinesMap["target"] = "js"

  when defined(js):
    gDefinesMap["backend"] = "html5"
  else:
    gDefinesMap["backend"] = "sdl-pixie"

proc getAll*(): Table[string, string] =
  populate()
  gDefinesMap

proc set*(name: string, value: string, overwrite: bool = false) =
  populate()
  if overwrite or not gDefinesMap.hasKey(name):
    gDefinesMap[name] = value

proc get*(name: string, defaultValue: string = ""): string =
  populate()
  gDefinesMap.getOrDefault(name, defaultValue)

proc exists*(name: string): bool =
  populate()
  gDefinesMap.hasKey(name)
