## DOM assets backend: resolves resource ids against the embedded assets, then (for images) URLs.
import std/strutils
import ../../../assets/image_info
import ../../../assets/font_info
import ./assets_base
import ../../image_data
import ../../font_data
import ../../embedded_assets
export assets_base

type
  AssetsImpl* = ref object of AssetsBase

proc readResourceBytes*(resourceId: string, found: var bool): string =
  found = true
  if hasEmbedded(resourceId): return getEmbedded(resourceId)
  found = false

method getTextDelegate*(self: AssetsImpl, resourceId: string): string =
  var found: bool
  let b = readResourceBytes(resourceId, found)
  if found: b else: ""

proc assetBaseUrl(): string =
  ## where the page serves the theme images from (window.nimuiAssetBase, default "assets/")
  var b: cstring = "assets/"
  {.emit: "if (typeof window.nimuiAssetBase === 'string') `b` = window.nimuiAssetBase;".}
  $b

method imageFromFile*(self: AssetsImpl, filename: string, callback: proc(info: ImageInfo) {.closure.}) =
  var w, h: int
  let inlineUrl = inlineImageUrl(filename)
  let url = if inlineUrl.len > 0: inlineUrl else: assetBaseUrl() & filename
  if extraImageSize(filename, w, h):
    callback(ImageInfo(data: newImageData(url, w, h), width: w, height: h))
    return
  if embeddedImageSize(filename, w, h):
    callback(ImageInfo(data: newImageData(url, w, h), width: w, height: h))
    return
  var found: bool
  let bytes = readResourceBytes(filename, found)
  if found: self.imageFromBytes(bytes, callback)
  else: procCall self.AssetsBase.imageFromFile(filename, callback)

method getFontInternal*(self: AssetsImpl, resourceId: string, callback: proc(info: FontInfo) {.closure.}) =
  procCall self.AssetsBase.getFontInternal(resourceId, callback)

proc imageInfoFromImageData*(self: AssetsImpl, d: ImageData): ImageInfo =
  ImageInfo(data: d, width: d.width, height: d.height)

proc newAssetsImpl*(): AssetsImpl = AssetsImpl()
