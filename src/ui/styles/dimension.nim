## CSS dimensional unit representation supporting fixed, responsive, and calculated values.

type
  DimensionKind* = enum
    dimPercent
    dimPx
    dimVw
    dimVh
    dimRem
    dimCalc

  Dimension* = object
    case kind*: DimensionKind
    of dimPercent, dimPx, dimVw, dimVh, dimRem:
      value*: float
    of dimCalc:
      calcStr*: string

proc dimPercent*(val: float): Dimension {.inline.} =
  Dimension(kind: dimPercent, value: val)

proc dimPx*(val: float): Dimension {.inline.} =
  Dimension(kind: dimPx, value: val)

proc dimVw*(val: float): Dimension {.inline.} =
  Dimension(kind: dimVw, value: val)

proc dimVh*(val: float): Dimension {.inline.} =
  Dimension(kind: dimVh, value: val)

proc dimRem*(val: float): Dimension {.inline.} =
  Dimension(kind: dimRem, value: val)

proc dimCalc*(str: string): Dimension {.inline.} =
  Dimension(kind: dimCalc, calcStr: str)

proc `==`*(a, b: Dimension): bool =
  if a.kind != b.kind: return false
  case a.kind
  of dimCalc: a.calcStr == b.calcStr
  else: a.value == b.value

proc `$`*(d: Dimension): string =
  case d.kind
  of dimPercent: $d.value & "%"
  of dimPx: $d.value & "px"
  of dimVw: $d.value & "vw"
  of dimVh: $d.value & "vh"
  of dimRem: $d.value & "rem"
  of dimCalc: "calc(" & d.calcStr & ")"
