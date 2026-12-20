## Persistent configuration state manager with browser LocalStorage and native JSON backends.

import std/[json, strutils]

type
  ISettingsPersister* = ref object of RootObj

method set*(self: ISettingsPersister, name, value: string) {.base.} = discard
method get*(self: ISettingsPersister, name: string): string {.base.} = ""

when defined(js):
  type
    LocalStorageSettingsPersister* = ref object of ISettingsPersister

  proc newLocalStorageSettingsPersister*(): LocalStorageSettingsPersister =
    LocalStorageSettingsPersister()

  method set*(self: LocalStorageSettingsPersister, name, value: string) =
    {.emit: "window.localStorage.setItem(`name`, `value`);".}

  method get*(self: LocalStorageSettingsPersister, name: string): string =
    var res: cstring
    {.emit: "`res` = window.localStorage.getItem(`name`);".}
    if res.isNil: "" else: $res

else:
  import std/os

  type
    FileSettingsPersister* = ref object of ISettingsPersister
      filename*: string

  proc newFileSettingsPersister*(filename: string = "settings.json"): FileSettingsPersister =
    FileSettingsPersister(filename: filename)

  method set*(self: FileSettingsPersister, name, value: string) =
    var data = newJObject()
    if fileExists(self.filename):
      try: data = parseJson(readFile(self.filename))
      except Exception: discard
    data[name] = %value
    writeFile(self.filename, pretty(data))

  method get*(self: FileSettingsPersister, name: string): string =
    if not fileExists(self.filename): return ""
    try:
      let data = parseJson(readFile(self.filename))
      if data.hasKey(name): return data[name].getStr()
    except Exception: discard
    ""

type
  SettingsManager* = ref object
    persister: ISettingsPersister

var gSettingsManagerInstance: SettingsManager = nil

proc instance*(): SettingsManager =
  if gSettingsManagerInstance.isNil:
    gSettingsManagerInstance = SettingsManager()
    when defined(js):
      gSettingsManagerInstance.persister = newLocalStorageSettingsPersister()
    else:
      gSettingsManagerInstance.persister = newFileSettingsPersister()
  gSettingsManagerInstance

proc set*(self: SettingsManager, name, value: string) {.inline.} =
  self.persister.set(name, value)

proc get*(self: SettingsManager, name: string, defaultValue: string = ""): string =
  let v = self.persister.get(name)
  if v.len == 0: defaultValue else: v
