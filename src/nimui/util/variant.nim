## Dynamically-typed variant capable of holding primitives, collections, components, and resources.

import std/[strutils, math, times, tables]
import ../backend/image_data

type
  ## Root of every Component. Lives here so Variant can hold a Component
  ## without importing core/component_base (which imports Variant).
  ComponentRoot* = ref object of RootObj
    depth*: int
    componentReady*: bool

  VariantKind* = enum
    vkNull
    vkInt
    vkFloat
    vkString
    vkBool
    vkArray
    vkDataSource
    vkComponent
    vkDate
    vkImageData
    vkObject

  VariantObj* = object
    case kindVal*: VariantKind
    of vkNull: discard
    of vkInt: intVal*: int
    of vkFloat: floatVal*: float
    of vkString: strVal*: string
    of vkBool: boolVal*: bool
    of vkArray: arrVal*: seq[Variant]
    of vkDataSource: dsVal*: RootRef
    of vkComponent: compRef*: ComponentRoot
    of vkDate: dateVal*: Time
    of vkImageData: imgVal*: ImageData
    of vkObject: objVal*: Table[string, Variant]

  ## A reference type on purpose: variants are built once and never mutated, and copying a deep value object on every
  ## assignment/argument was one of the biggest costs of the JS target. `nil` is the null variant.
  Variant* = ref VariantObj

proc kind*(v: Variant): VariantKind {.inline.} =
  if v.isNil: vkNull else: v.kindVal

proc newVariant*(): Variant {.inline.} =
  nil

proc isNull*(v: Variant): bool {.inline.} =
  v.isNil or v.kindVal == vkNull

proc isInt*(v: Variant): bool {.inline.} =
  v.kind == vkInt

proc isFloat*(v: Variant): bool {.inline.} =
  v.kind == vkFloat

proc isNumber*(v: Variant): bool {.inline.} =
  v.kind in {vkInt, vkFloat}

proc isString*(v: Variant): bool {.inline.} =
  v.kind == vkString

proc isBool*(v: Variant): bool {.inline.} =
  v.kind == vkBool

proc isArray*(v: Variant): bool {.inline.} =
  v.kind == vkArray

proc isComponent*(v: Variant): bool {.inline.} =
  v.kind == vkComponent

proc isImageData*(v: Variant): bool {.inline.} =
  v.kind == vkImageData

proc isDataSource*(v: Variant): bool {.inline.} =
  v.kind == vkDataSource

proc isDate*(v: Variant): bool {.inline.} =
  v.kind == vkDate

proc isNaN*(v: Variant): bool {.inline.} =
  case v.kind
  of vkFloat: classify(v.floatVal) == fcNan
  of vkInt: false
  else: true

proc toNumber*(v: Variant): float =
  case v.kind
  of vkInt: float(v.intVal)
  of vkFloat: v.floatVal
  of vkString:
    try: parseFloat(v.strVal)
    except ValueError: 0.0
  of vkBool: (if v.boolVal: 1.0 else: 0.0)
  else: 0.0

proc toInt*(v: Variant): int =
  case v.kind
  of vkInt: v.intVal
  of vkFloat: int(v.floatVal)
  of vkString:
    try: parseInt(v.strVal)
    except ValueError: 0
  of vkBool: (if v.boolVal: 1 else: 0)
  else: 0

proc toFloat*(v: Variant): float {.inline.} =
  v.toNumber()

proc toBool*(v: Variant): bool =
  case v.kind
  of vkBool: v.boolVal
  of vkString: v.strVal.toLowerAscii() in ["true", "1", "yes"]
  of vkInt: v.intVal != 0
  of vkFloat: v.floatVal != 0.0
  else: false

proc toString*(v: Variant): string =
  case v.kind
  of vkNull: ""
  of vkInt: $v.intVal
  of vkFloat: $v.floatVal
  of vkString: v.strVal
  of vkBool: $v.boolVal
  of vkArray:
    var parts: seq[string] = @[]
    for it in v.arrVal: parts.add(it.toString())
    "@[" & parts.join(", ") & "]"
  of vkDate: $v.dateVal
  of vkObject: (if v.objVal.hasKey("text"): v.objVal["text"].toString() else: "")
  of vkComponent, vkDataSource, vkImageData: ""

proc `$`*(v: Variant): string {.inline.} =
  v.toString()

# Constructors / Converters
converter toVariant*(i: int): Variant {.inline.} = Variant(kindVal: vkInt, intVal: i)
converter toVariant*(f: float): Variant {.inline.} = Variant(kindVal: vkFloat, floatVal: f)
converter toVariant*(s: string): Variant {.inline.} = Variant(kindVal: vkString, strVal: s)
converter toVariant*(b: bool): Variant {.inline.} = Variant(kindVal: vkBool, boolVal: b)
converter toVariant*(c: ComponentRoot): Variant {.inline.} =
  if c.isNil: Variant(kindVal: vkNull) else: Variant(kindVal: vkComponent, compRef: c)
converter toVariant*(img: ImageData): Variant {.inline.} =
  if img.isNil: Variant(kindVal: vkNull) else: Variant(kindVal: vkImageData, imgVal: img)
converter toVariant*(d: Time): Variant {.inline.} = Variant(kindVal: vkDate, dateVal: d)

proc newObjectVariant*(): Variant = Variant(kindVal: vkObject, objVal: initTable[string, Variant]())
proc isObject*(v: Variant): bool {.inline.} = v.kind == vkObject
proc hasField*(v: Variant, name: string): bool = v.kind == vkObject and v.objVal.hasKey(name)
proc getField*(v: Variant, name: string): Variant =
  if v.kind == vkObject and v.objVal.hasKey(name): v.objVal[name] else: Variant(kindVal: vkNull)
proc setField*(v: var Variant, name: string, value: Variant) =
  if v.kind != vkObject: v = newObjectVariant()
  v.objVal[name] = value

proc toVariantSeq*(arr: openArray[Variant]): Variant =
  Variant(kindVal: vkArray, arrVal: @arr)

proc `==`*(a, b: Variant): bool =
  if a.kind == vkNull and b.kind == vkNull: return true
  if a.kind == vkNull or b.kind == vkNull: return false
  if a.isNumber and b.isNumber:
    return a.toNumber() == b.toNumber()
  if a.kind == vkBool and b.kind == vkBool:
    return a.boolVal == b.boolVal
  if a.kind == vkString and b.kind == vkString:
    return a.strVal == b.strVal
  if a.kind == b.kind:
    case a.kind
    of vkComponent: return a.compRef == b.compRef
    of vkImageData: return a.imgVal == b.imgVal
    of vkDate: return a.dateVal == b.dateVal
    of vkObject:
      if a.objVal.len != b.objVal.len: return false
      for k, x in a.objVal:
        if not b.objVal.hasKey(k) or not (x == b.objVal[k]): return false
      return true
    else: return false
  false

proc `+`*(a, b: Variant): Variant =
  if a.isNumber and b.isNumber:
    return toVariant(a.toNumber() + b.toNumber())
  if a.isString or b.isString:
    return toVariant(a.toString() & b.toString())
  raise newException(ValueError, "Variant operation + unsupported between " & $a.kind & " and " & $b.kind)

proc `-`*(a, b: Variant): Variant =
  if a.isNumber and b.isNumber:
    return toVariant(a.toNumber() - b.toNumber())
  if a.isString and b.isString:
    return toVariant(a.strVal.replace(b.strVal, ""))
  raise newException(ValueError, "Variant operation - unsupported between " & $a.kind & " and " & $b.kind)

proc `*`*(a, b: Variant): Variant =
  if a.isNumber and b.isNumber:
    return toVariant(a.toNumber() * b.toNumber())
  raise newException(ValueError, "Variant operation * unsupported")

proc `/`*(a, b: Variant): Variant =
  if a.isNumber and b.isNumber:
    return toVariant(a.toNumber() / b.toNumber())
  raise newException(ValueError, "Variant operation / unsupported")

proc `<`*(a, b: Variant): bool =
  if a.isNumber and b.isNumber: return a.toNumber() < b.toNumber()
  if a.isString and b.isString: return a.strVal < b.strVal
  false

proc `<=`*(a, b: Variant): bool =
  if a.isNumber and b.isNumber: return a.toNumber() <= b.toNumber()
  if a.isString and b.isString: return a.strVal <= b.strVal
  false

proc `>`*(a, b: Variant): bool =
  if a.isNumber and b.isNumber: return a.toNumber() > b.toNumber()
  if a.isString and b.isString: return a.strVal > b.strVal
  false

proc `>=`*(a, b: Variant): bool =
  if a.isNumber and b.isNumber: return a.toNumber() >= b.toNumber()
  if a.isString and b.isString: return a.strVal >= b.strVal
  false

proc fromDynamicString*(s: string): Variant =
  let str = s.strip()
  if str.len == 0:
    return toVariant("")
  if str.toLowerAscii() == "true": return toVariant(true)
  if str.toLowerAscii() == "false": return toVariant(false)
  try:
    if '.' in str:
      return toVariant(parseFloat(str))
    else:
      return toVariant(parseInt(str))
  except ValueError:
    return toVariant(str)
