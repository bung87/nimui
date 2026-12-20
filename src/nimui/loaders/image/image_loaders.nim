## Extensible image loading pipeline with URI schema routing (file://, http://, data:).

import std/[strutils, tables]
when defined(js):
  import ../../backend/web/dom_util
else:
  import std/httpclient
import ../../util/variant
import ../../assets/image_info
import ../../backend/assets_base
import ../../toolkit_assets
export image_info

type
  ImageLoaderBase* = ref object of RootObj

  AssetImageLoader* = ref object of ImageLoaderBase
    assets*: AssetsBase

  FileImageLoader* = ref object of ImageLoaderBase
    assets*: AssetsBase

  HttpImageLoader* = ref object of ImageLoaderBase
    assets*: AssetsBase

  ImageLoaderInfo* = object
    prefix*: string
    ctor*: proc(): ImageLoaderBase {.closure.}
    instance*: ImageLoaderBase

  ImageLoader* = ref object
    registeredLoaders: Table[string, ImageLoaderInfo]
    assets*: AssetsBase

method load*(self: ImageLoaderBase, resource: Variant, callback: proc(info: ImageInfo) {.closure.}) {.base.} =
  callback(ImageInfo())

method load*(self: AssetImageLoader, resource: Variant, callback: proc(info: ImageInfo) {.closure.}) =
  self.assets.imageFromFile(resource.toString(), callback)

method load*(self: FileImageLoader, resource: Variant, callback: proc(info: ImageInfo) {.closure.}) =
  var path = resource.toString()
  if path.startsWith("file://"):
    path = path[7 .. ^1]
  self.assets.imageFromFile(path, callback)

method load*(self: HttpImageLoader, resource: Variant, callback: proc(info: ImageInfo) {.closure.}) =
  let url = resource.toString()
  when defined(js):
    let assets = self.assets
    fetchBytes(url, proc(ok: bool, bytes: string) =
      if ok: assets.imageFromBytes(bytes, callback)
      else: callback(ImageInfo()))
  else:
    try:
      var client = newHttpClient()
      let response = client.getContent(url)
      self.assets.imageFromBytes(response, callback)
    except Exception:
      callback(ImageInfo())

var gImageLoader: ImageLoader = nil

proc instance*(): ImageLoader =
  if gImageLoader.isNil:
    gImageLoader = ImageLoader(
      registeredLoaders: initTable[string, ImageLoaderInfo](),
      assets: AssetsBase(toolkit_assets.instance())
    )
    # Register defaults
    let fLoader = FileImageLoader(assets: gImageLoader.assets)
    gImageLoader.registeredLoaders["file"] = ImageLoaderInfo(prefix: "file", instance: fLoader)
    let hLoader = HttpImageLoader(assets: gImageLoader.assets)
    gImageLoader.registeredLoaders["http"] = ImageLoaderInfo(prefix: "http", instance: hLoader)
    gImageLoader.registeredLoaders["https"] = ImageLoaderInfo(prefix: "https", instance: hLoader)
  gImageLoader

proc load*(self: ImageLoader, resource: Variant, callback: proc(info: ImageInfo) {.closure.}) =
  let s = resource.toString()
  let colonIdx = s.find("://")
  if colonIdx != -1:
    let schema = s[0 ..< colonIdx]
    if self.registeredLoaders.hasKey(schema):
      self.registeredLoaders[schema].instance.load(resource, callback)
      return
  # Fallback to direct file loading
  self.assets.imageFromFile(s, callback)
