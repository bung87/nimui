## Numerical utility routines, rounding algorithms, and clamping helpers.

import std/math

const
  MaxInt*: int32 = high(int32)
  MinInt*: int32 = low(int32)
  MaxFloatDifference*: float = 0.0000001

proc distance*(x1, y1, x2, y2: float): float {.inline.} =
  ## Computes the Euclidean distance between two points (x1, y1) and (x2, y2).
  hypot(x1 - x2, y1 - y2)

proc precision*(v: float): int =
  ## Returns the number of significant decimal digits (up to 7 for 32-bit float accuracy).
  var e = 1.0
  var p = 0
  while abs((math.round(v * e) / e) - v) > MaxFloatDifference and p < 7:
    e *= 10.0
    inc p
  result = p

proc round*(v: float, precision: int = 0): float {.inline.} =
  ## Rounds a floating point number to a given number of decimal places.
  if precision <= 0:
    return math.round(v)
  let mult = 10.0 ^ precision
  result = math.round(v * mult) / mult

proc fmodulo*(v1, v2: float): float =
  ## Computes the floating point remainder of v1 / v2 preserving decimal precision.
  if not (classify(v1) in {fcNormal, fcSubnormal, fcZero}) or
     not (classify(v2) in {fcNormal, fcSubnormal, fcZero}) or v2 == 0.0:
    return NaN

  let p = max(precision(v1), precision(v2))
  var e = 1.0
  for _ in 0 ..< p:
    e *= 10.0

  let i1 = int64(round(v1 * e))
  let i2 = int64(round(v2 * e))
  if i2 == 0:
    return NaN

  result = round(float(i1 mod i2) / e, p)

proc roundToNearest*(v: float, n: float): float =
  ## Rounds value `v` to the nearest multiple of `n`.
  if not (classify(v) in {fcNormal, fcSubnormal, fcZero}) or
     not (classify(n) in {fcNormal, fcSubnormal, fcZero}) or n == 0.0:
    return NaN

  let p = max(precision(v), precision(n))
  let inv = 1.0 / n
  result = round(round(v * inv) / inv, p)

proc clamp*(v: float, minVal: float, maxVal: float): float {.inline.} =
  ## Constrains value `v` to stay between `minVal` and `maxVal`.
  if classify(v) == fcNan:
    return minVal
  if v < minVal:
    return minVal
  elif v > maxVal:
    return maxVal
  result = v

proc min*(numbers: openArray[float]): float =
  ## Returns the smallest value in an array of numbers.
  if numbers.len == 0:
    return 0.0
  result = numbers[0]
  for i in 1 ..< numbers.len:
    if numbers[i] < result:
      result = numbers[i]

proc max*(numbers: openArray[float]): float =
  ## Returns the largest value in an array of numbers.
  if numbers.len == 0:
    return 0.0
  result = numbers[0]
  for i in 1 ..< numbers.len:
    if numbers[i] > result:
      result = numbers[i]

proc wrapCircular*(v: float, maxVal: float): float {.inline.} =
  ## Wraps a value into the interval [0, maxVal).
  var res = v mod maxVal
  if res < 0.0:
    res += maxVal
  result = res
