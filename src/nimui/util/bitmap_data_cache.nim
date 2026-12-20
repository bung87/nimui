## Raster cache mapping bounding box identifiers to pre-rendered textures.

import std/tables
import ../geom/rectangle

type
  BitmapDataCache*[T] = ref object
    cache: Table[string, T]

proc newBitmapDataCache*[T](): BitmapDataCache[T] =
  BitmapDataCache[T](cache: initTable[string, T]())

proc rectId*(rc: Rectangle): string =
  ## Builds a spatial cache key from a rectangle.
  if rc.isNil:
    return "nil"
  $rc.left & "_" & $rc.top & "_" & $rc.width & "_" & $rc.height

proc get*[T](self: BitmapDataCache[T], id: string): T =
  self.cache.getOrDefault(id)

proc set*[T](self: BitmapDataCache[T], id: string, data: T) =
  self.cache[id] = data

proc hasKey*[T](self: BitmapDataCache[T], id: string): bool =
  self.cache.hasKey(id)

proc clear*[T](self: BitmapDataCache[T]) =
  self.cache.clear()
