## Abstract syntax tree node for CSS parsed style values.

import ../constants/unit_time
import ./dimension

type
  ValueKind* = enum
    vkNone
    vkString
    vkNumber
    vkBool
    vkDimension
    vkColor
    vkCall
    vkConstant
    vkComposite
    vkTime

  Value* = ref object
    case kind*: ValueKind
    of vkNone: discard
    of vkString: strVal*: string
    of vkNumber: numVal*: float
    of vkBool: boolVal*: bool
    of vkDimension: dimVal*: Dimension
    of vkColor: colVal*: int
    of vkCall:
      fnName*: string
      fnArgs*: seq[Value]
    of vkConstant: constVal*: string
    of vkComposite: compList*: seq[Value]
    of vkTime:
      timeVal*: float
      timeUnit*: UnitTime

# Constructors
proc valNone*(): Value {.inline.} = Value(kind: vkNone)
proc valString*(v: string): Value {.inline.} = Value(kind: vkString, strVal: v)
proc valNumber*(v: float): Value {.inline.} = Value(kind: vkNumber, numVal: v)
proc valBool*(v: bool): Value {.inline.} = Value(kind: vkBool, boolVal: v)
proc valDimension*(d: Dimension): Value {.inline.} = Value(kind: vkDimension, dimVal: d)
proc valColor*(c: int): Value {.inline.} = Value(kind: vkColor, colVal: c)
proc valCall*(f: string, vl: seq[Value]): Value {.inline.} = Value(kind: vkCall, fnName: f, fnArgs: vl)
proc valConstant*(c: string): Value {.inline.} = Value(kind: vkConstant, constVal: c)
proc valComposite*(vl: seq[Value]): Value {.inline.} = Value(kind: vkComposite, compList: vl)
proc valTime*(t: float, u: UnitTime): Value {.inline.} = Value(kind: vkTime, timeVal: t, timeUnit: u)
