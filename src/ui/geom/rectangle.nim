## 2D axis-aligned bounding box representation and collision algorithms.

import std/math

type
  Rectangle* = ref object
    left*: float
    top*: float
    width*: float
    height*: float
    intersectionCache: Rectangle

proc newRectangle*(left: float = 0.0, top: float = 0.0, width: float = 0.0, height: float = 0.0): Rectangle =
  Rectangle(left: left, top: top, width: width, height: height, intersectionCache: nil)

proc set*(r: Rectangle, left: float = 0.0, top: float = 0.0, width: float = 0.0, height: float = 0.0) {.inline.} =
  r.left = left
  r.top = top
  r.width = width
  r.height = height

proc right*(r: Rectangle): float {.inline.} =
  r.left + r.width

proc `right=`*(r: Rectangle, value: float) {.inline.} =
  r.width = value - r.left

proc bottom*(r: Rectangle): float {.inline.} =
  r.top + r.height

proc `bottom=`*(r: Rectangle, value: float) {.inline.} =
  r.height = value - r.top

proc inflate*(r: Rectangle, dx: float, dy: float) {.inline.} =
  r.left -= dx
  r.width += dx * 2.0
  r.top -= dy
  r.height += dy * 2.0

proc equals*(this: Rectangle, rc: Rectangle): bool =
  if rc.isNil:
    return false
  this.left == rc.left and this.top == rc.top and
    this.width == rc.width and this.height == rc.height

proc `==`*(a, b: Rectangle): bool =
  if a.isNil and b.isNil: return true
  if a.isNil or b.isNil: return false
  a.equals(b)

proc containsPoint*(r: Rectangle, x: float, y: float): bool {.inline.} =
  x >= r.left and x < (r.left + r.width) and
  y >= r.top and y < (r.top + r.height)

proc containsRect*(this: Rectangle, rect: Rectangle): bool =
  if rect.isNil:
    return false
  if rect.width <= 0.0 or rect.height <= 0.0:
    rect.left > this.left and rect.top > this.top and
      rect.right < this.right and rect.bottom < this.bottom
  else:
    rect.left >= this.left and rect.top >= this.top and
      rect.right <= this.right and rect.bottom <= this.bottom

proc intersects*(this: Rectangle, rect: Rectangle): bool =
  if rect.isNil:
    return false
  let x0 = if this.left < rect.left: rect.left else: this.left
  let x1 = if this.right > rect.right: rect.right else: this.right
  if x1 <= x0:
    return false

  let y0 = if this.top < rect.top: rect.top else: this.top
  let y1 = if this.bottom > rect.bottom: rect.bottom else: this.bottom
  y1 > y0

proc intersection*(this: Rectangle, rect: Rectangle, noAlloc: bool = true): Rectangle =
  if rect.isNil:
    return if noAlloc: (if this.intersectionCache.isNil: this.intersectionCache = newRectangle(); this.intersectionCache.set(); this.intersectionCache) else: newRectangle()

  if noAlloc and this.intersectionCache.isNil:
    this.intersectionCache = newRectangle()

  let x0 = if this.left < rect.left: rect.left else: this.left
  let x1 = if this.right > rect.right: rect.right else: this.right
  if x1 <= x0:
    if noAlloc:
      this.intersectionCache.set()
      return this.intersectionCache
    else:
      return newRectangle()

  let y0 = if this.top < rect.top: rect.top else: this.top
  let y1 = if this.bottom > rect.bottom: rect.bottom else: this.bottom
  if y1 <= y0:
    if noAlloc:
      this.intersectionCache.set()
      return this.intersectionCache
    else:
      return newRectangle()

  let res = if noAlloc: this.intersectionCache else: newRectangle()
  res.set(x0, y0, x1 - x0, y1 - y0)
  result = res

proc toInts*(r: Rectangle) {.inline.} =
  r.left = float(int(r.left))
  r.top = float(int(r.top))
  r.width = float(int(r.width))
  r.height = float(int(r.height))

proc copy*(r: Rectangle): Rectangle {.inline.} =
  newRectangle(r.left, r.top, r.width, r.height)

proc `$`*(r: Rectangle): string =
  if r.isNil:
    return "{nil}"
  "{left: " & $r.left & ", top: " & $r.top & ", bottom: " & $r.bottom &
    ", right: " & $r.right & ", width: " & $r.width & ", height: " & $r.height & "}"
