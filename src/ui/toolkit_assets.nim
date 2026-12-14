## Asset manager caching raster textures, fonts, and external stylesheets.

import std/tables
import ./backend/assets_impl
export assets_impl
import ./assets/font_info
import ./assets/image_info

type
  ToolkitAssets* = ref object of AssetsImpl
    fontCache: Table[string, FontInfo]
    imageCache: Table[string, ImageInfo]

var gToolkitAssetsInstance: ToolkitAssets = nil

proc instance*(): ToolkitAssets =
  if gToolkitAssetsInstance.isNil:
    gToolkitAssetsInstance = ToolkitAssets(
      fontCache: initTable[string, FontInfo](),
      imageCache: initTable[string, ImageInfo]()
    )
  gToolkitAssetsInstance

proc cacheImage*(self: ToolkitAssets, resourceId: string, imageInfo: ImageInfo) =
  self.imageCache[resourceId] = imageInfo

proc getCachedImage*(self: ToolkitAssets, resourceId: string): ImageInfo =
  self.imageCache.getOrDefault(resourceId)

proc getImage*(self: ToolkitAssets, resourceId: string, callback: proc(info: ImageInfo) {.closure.}) =
  if self.imageCache.hasKey(resourceId):
    callback(self.imageCache[resourceId])
  else:
    self.imageFromFile(resourceId, proc(info: ImageInfo) =
      if not info.data.isNil:
        self.cacheImage(resourceId, info)
      callback(info)
    )

proc getFont*(self: ToolkitAssets, resourceId: string, callback: proc(info: FontInfo) {.closure.}) =
  if self.fontCache.hasKey(resourceId):
    callback(self.fontCache[resourceId])
  else:
    self.getFontInternal(resourceId, proc(info: FontInfo) =
      if not info.data.isNil:
        self.fontCache[resourceId] = info
      callback(info)
    )
