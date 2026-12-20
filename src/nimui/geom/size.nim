## 2D dimensional size representation.

import std/math

type
  Size* = ref object
    width*: float
    height*: float

proc newSize*(width: float = 0.0, height: float = 0.0): Size =
  Size(width: width, height: height)

proc round*(s: Size) {.inline.} =
  s.width = round(s.width)
  s.height = round(s.height)

proc `==`*(a, b: Size): bool =
  if a.isNil and b.isNil: return true
  if a.isNil or b.isNil: return false
  a.width == b.width and a.height == b.height

proc copy*(s: Size): Size {.inline.} =
  newSize(s.width, s.height)

proc `$`*(s: Size): string =
  if s.isNil: "[nil]" else: "[" & $s.width & "x" & $s.height & "]"
