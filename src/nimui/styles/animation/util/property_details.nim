## Numeric property interpolation tracking state.

import std/options

type
  PropertyDetails*[T] = ref object
    target*: T
    propertyName*: string
    start*: float
    change*: float
    lastValue*: Option[float]

proc newPropertyDetails*[T](target: T, propName: string, start, change: float): PropertyDetails[T] =
  PropertyDetails[T](
    target: target,
    propertyName: propName,
    start: start,
    change: change,
    lastValue: none(float)
  )
