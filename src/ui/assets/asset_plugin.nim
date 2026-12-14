## Interceptor pipeline plugin for resolving and mutating asset URLs and paths.

import std/tables

type
  AssetPlugin* = ref object of RootObj
    props*: Table[string, string]

proc newAssetPlugin*(): AssetPlugin =
  AssetPlugin(props: initTable[string, string]())

method setProperty*(self: AssetPlugin, name: string, value: string) {.base.} =
  self.props[name] = value

method getProperty*(self: AssetPlugin, name: string, defaultValue: string = ""): string {.base.} =
  self.props.getOrDefault(name, defaultValue)

method invoke*(self: AssetPlugin, asset: string): string {.base.} =
  asset
