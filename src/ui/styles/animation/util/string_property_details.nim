## String and discrete value transition tracking state.

type
  StringPropertyDetails*[T] = ref object
    target*: T
    propertyName*: string
    start*: string
    endVal*: string
    startInt*: int
    changeInt*: int
    pattern*: string
    isVariant*: bool

proc newStringPropertyDetails*[T](target: T, propName: string, start, endVal: string): StringPropertyDetails[T] =
  StringPropertyDetails[T](
    target: target,
    propertyName: propName,
    start: start,
    endVal: endVal,
    startInt: 0,
    changeInt: 0,
    pattern: "",
    isVariant: false
  )
