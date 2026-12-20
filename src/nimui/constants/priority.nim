## Execution and event dispatch priority levels.

type
  Priority* = distinct int

const
  PriorityLowest*  = Priority(-1000)
  PriorityLow*     = Priority(-100)
  PriorityNormal*  = Priority(0)
  PriorityHigh*    = Priority(100)
  PriorityHighest* = Priority(1000)

proc `==`*(a, b: Priority): bool {.borrow.}
proc `<`*(a, b: Priority): bool {.borrow.}
proc `<=`*(a, b: Priority): bool {.borrow.}
proc `$`*(p: Priority): string {.borrow.}
proc cmp*(a, b: Priority): int {.borrow.}

converter toInt*(p: Priority): int {.inline.} =
  int(p)

converter toPriority*(i: int): Priority {.inline.} =
  Priority(i)
