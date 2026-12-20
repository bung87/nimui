## Asset path transformer matching prefixes, suffixes, and extensions.

import std/[strutils, tables]
import ./asset_plugin
export asset_plugin

type
  AssetNamePlugin* = ref object of AssetPlugin
    startsWith*: string
    prefix*: string
    replaceWith*: string
    removeExtension*: bool
    findChars*: string
    endsWith*: string

proc newAssetNamePlugin*(): AssetNamePlugin =
  result = AssetNamePlugin()
  result.props = initTable[string, string]()

method setProperty*(self: AssetNamePlugin, name: string, value: string) =
  case name
  of "startsWith": self.startsWith = value
  of "prefix": self.prefix = value
  of "replaceWith": self.replaceWith = value
  of "removeExtension": self.removeExtension = (value.toLowerAscii() == "true")
  of "findChars": self.findChars = value
  of "endsWith": self.endsWith = value
  else:
    procCall self.AssetPlugin.setProperty(name, value)

method invoke*(self: AssetNamePlugin, asset: string): string =
  var cur = asset
  var matched = true
  var compare = ""

  if self.startsWith.len > 0:
    matched = cur.startsWith(self.startsWith)
    compare = self.startsWith

  if self.endsWith.len > 0:
    matched = cur.endsWith(self.endsWith)
    compare = self.endsWith

  if matched:
    if self.prefix.len > 0:
      cur = self.prefix & cur
    if self.replaceWith.len > 0:
      if compare.len > 0:
        cur = cur.replace(compare, self.replaceWith)
      for ch in self.findChars:
        cur = cur.replace($ch, self.replaceWith)
    if self.removeExtension:
      let dot = cur.rfind('.')
      if dot != -1:
        cur = cur[0 ..< dot]
  cur
