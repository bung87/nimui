## Arithmetic, boolean, and comparison expression evaluator.

import std/[strutils, tables, math]
import ../util/defines

type
  EvalOp* {.pure.} = enum
    None, Add, Sub, Mul, Div, Eq, Neq, Gt, Gte, Lt, Lte, And, Or

proc evalSingle(s: string, context: Table[string, string]): string =
  let clean = s.strip()
  if clean.len == 0: return ""

  # Check Boolean literals
  if clean == "true": return "true"
  if clean == "false": return "false"

  # Comparison operators
  const Ops = [
    ("==", EvalOp.Eq), ("!=", EvalOp.Neq),
    (">=", EvalOp.Gte), ("<=", EvalOp.Lte),
    (">", EvalOp.Gt), ("<", EvalOp.Lt),
    ("+", EvalOp.Add), ("-", EvalOp.Sub),
    ("*", EvalOp.Mul), ("/", EvalOp.Div)
  ]

  for pair in Ops:
    let idx = clean.find(pair[0])
    if idx > 0 and idx < clean.len - pair[0].len:
      let left = evalSingle(clean[0 ..< idx].strip(), context)
      let right = evalSingle(clean[idx + pair[0].len .. ^1].strip(), context)

      case pair[1]
      of EvalOp.Eq: return $(left == right)
      of EvalOp.Neq: return $(left != right)
      of EvalOp.Gt, EvalOp.Gte, EvalOp.Lt, EvalOp.Lte, EvalOp.Add, EvalOp.Sub, EvalOp.Mul, EvalOp.Div:
        try:
          let lf = parseFloat(left)
          let rf = parseFloat(right)
          case pair[1]
          of EvalOp.Gt: return $(lf > rf)
          of EvalOp.Gte: return $(lf >= rf)
          of EvalOp.Lt: return $(lf < rf)
          of EvalOp.Lte: return $(lf <= rf)
          of EvalOp.Add: return $(lf + rf)
          of EvalOp.Sub: return $(lf - rf)
          of EvalOp.Mul: return $(lf * rf)
          of EvalOp.Div: return if rf != 0: $(lf / rf) else: "0"
          else: discard
        except ValueError:
          discard
      else: discard

  # Variable lookup
  if context.hasKey(clean):
    return context[clean]

  if defines.exists(clean):
    return defines.get(clean)

  # Quoted strings
  if (clean.startsWith("\"") and clean.endsWith("\"")) or
     (clean.startsWith("'") and clean.endsWith("'")):
    return clean[1 .. ^2]

  clean

proc eval*(s: string, context = initTable[string, string]()): string =
  if "||" in s:
    for part in s.split("||"):
      let res = eval(part.strip(), context)
      if res == "true": return "true"
    return "false"

  if "&&" in s:
    for part in s.split("&&"):
      let res = eval(part.strip(), context)
      if res != "true": return "false"
    return "true"

  evalSingle(s, context)

proc evalCondition*(condition: string): bool =
  eval(condition) == "true"
