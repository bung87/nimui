## SDL3/Pixie assets backend: resolves resource ids against embedded assets, then the filesystem,
## and decodes images/fonts into Pixie types.

import std/[os, strutils]
import pixie
import ../../../assets/image_info
import ../../../assets/font_info
import ./assets_base
import ./image_data
import ./font_data
import ../../embedded_assets
export assets_base

type
  AssetsImpl* = ref object of AssetsBase

proc readResourceBytes*(resourceId: string, found: var bool): string =
  ## embedded -> as-given path -> <assets dir>/<id> -> <exe dir>/assets/<id>
  found = true
  if hasEmbedded(resourceId): return getEmbedded(resourceId)
  var cands = @[resourceId, assetsDirOnDisk() / resourceId, getAppDir() / "assets" / resourceId]
  for root in assetRoots(): cands.add root / resourceId
  for cand in cands:
    if fileExists(cand):
      try: return readFile(cand)
      except IOError: discard
  found = false

proc extensionFromMagicBytes*(bytes: string): string =
  if bytes.len >= 3 and bytes[0] == '\xFF' and bytes[1] == '\xD8' and bytes[2] == '\xFF': "jpeg"
  elif bytes.len >= 8 and bytes[0 .. 7] == "\x89PNG\r\n\x1A\n": "png"
  elif bytes.len >= 3 and bytes[0 .. 2] == "GIF": "gif"
  elif bytes.len >= 2 and bytes[0 .. 1] == "BM": "bmp"
  else: ""

method getTextDelegate*(self: AssetsImpl, resourceId: string): string =
  var found: bool
  let b = readResourceBytes(resourceId, found)
  if found: b else: ""

method imageFromBytes*(self: AssetsImpl, bytes: string, callback: proc(info: ImageInfo) {.closure.}) =
  try:
    let img = decodeImageSized(bytes)
    callback(ImageInfo(data: newImageData(img), width: img.width, height: img.height))
  except PixieError, IOError, ValueError:
    callback(ImageInfo())

method imageFromFile*(self: AssetsImpl, filename: string, callback: proc(info: ImageInfo) {.closure.}) =
  var found: bool
  let bytes = readResourceBytes(filename, found)
  if not found:
    callback(ImageInfo())
    return
  self.imageFromBytes(bytes, callback)

method getFontInternal*(self: AssetsImpl, resourceId: string, callback: proc(info: FontInfo) {.closure.}) =
  var found: bool
  let bytes = readResourceBytes(resourceId, found)
  if not found:
    callback(FontInfo(name: resourceId, data: nil))
    return
  try:
    let tf = if bytes.len >= 4 and bytes[0 .. 3] == "OTTO": parseOtf(bytes) else: parseTtf(bytes)
    callback(FontInfo(name: resourceId, data: newFontData(resourceId, tf)))
  except PixieError, IOError, ValueError:
    callback(FontInfo(name: resourceId, data: nil))

proc imageInfoFromImageData*(self: AssetsImpl, d: ImageData): ImageInfo =
  ImageInfo(data: d, width: d.width, height: d.height)

proc newAssetsImpl*(): AssetsImpl = AssetsImpl()
