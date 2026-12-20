## Synchronous image cache keyed by resource id (port of kha ImageCache).
import std/tables
import ../assets/image_info
import ../toolkit_assets

var gCache = initTable[string, ImageInfo]()

proc hasImage*(id: string): bool = gCache.hasKey(id)

proc getImage*(id: string): ImageInfo =
  ## Loads (synchronously) on first use; returns an ImageInfo with nil data if missing.
  if gCache.hasKey(id): return gCache[id]
  var res = ImageInfo()
  toolkit_assets.instance().getImage(id, proc(info: ImageInfo) = res = info)
  if not res.data.isNil: gCache[id] = res   # don't cache misses: async backends may deliver later
  res

proc clearImageCache*() = gCache.clear()
