## 2D spatial coordinate point and vector operations.

import std/math

type
  Point* = ref object
    x*: float
    y*: float

proc newPoint*(x: float = 0.0, y: float = 0.0): Point =
  Point(x: x, y: y)

proc copy*(p: Point): Point {.inline.} =
  newPoint(p.x, p.y)

proc add*(this: Point, point: Point) {.inline.} =
  this.x += point.x
  this.y += point.y

proc subtract*(this: Point, point: Point) {.inline.} =
  this.x -= point.x
  this.y -= point.y

proc addCoords*(this: Point, dx: float, dy: float) {.inline.} =
  this.x += dx
  this.y += dy

proc subtractCoords*(this: Point, dx: float, dy: float) {.inline.} =
  this.x -= dx
  this.y -= dy

proc sum*(this: Point, point: Point): Point {.inline.} =
  newPoint(this.x + point.x, this.y + point.y)

proc diff*(this: Point, point: Point): Point {.inline.} =
  newPoint(this.x - point.x, this.y - point.y)

proc orthogonalCW*(this: Point): Point {.inline.} =
  ## Rotates clockwise by 90 degrees about the origin.
  newPoint(this.y, -this.x)

proc orthogonalCCW*(this: Point): Point {.inline.} =
  ## Rotates counter-clockwise by 90 degrees about the origin.
  newPoint(-this.y, this.x)

proc opposite*(this: Point): Point {.inline.} =
  newPoint(-this.x, -this.y)

proc revert*(this: Point) {.inline.} =
  this.x = -this.x
  this.y = -this.y

proc rotate*(this: Point, radians: float) =
  let c = cos(radians)
  let s = sin(radians)
  let nx = c * this.x - s * this.y
  let ny = s * this.x + c * this.y
  this.x = nx
  this.y = ny

proc rotated*(this: Point, radians: float): Point =
  let c = cos(radians)
  let s = sin(radians)
  newPoint(c * this.x - s * this.y, s * this.x + c * this.y)

proc length*(this: Point): float {.inline.} =
  hypot(this.x, this.y)

proc multiply*(this: Point, factor: float) {.inline.} =
  this.x *= factor
  this.y *= factor

proc product*(this: Point, factor: float): Point {.inline.} =
  newPoint(this.x * factor, this.y * factor)

proc normalize*(this: Point, targetLength: float) =
  if this.x == 0.0 and this.y == 0.0:
    return
  let norm = targetLength / this.length()
  this.multiply(norm)

proc normalized*(this: Point, targetLength: float): Point =
  if this.x == 0.0 and this.y == 0.0:
    return newPoint()
  let norm = targetLength / this.length()
  result = this.product(norm)

proc orth*(this: Point): Point {.inline.} =
  this.normalized(1.0)

proc `==`*(a, b: Point): bool =
  if a.isNil and b.isNil: return true
  if a.isNil or b.isNil: return false
  a.x == b.x and a.y == b.y

proc `$`*(p: Point): string =
  if p.isNil: "[nil]" else: "Point(" & $p.x & ", " & $p.y & ")"
