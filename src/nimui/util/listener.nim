## Encapsulates an event callback along with its dispatch priority.

when defined(js):
  type ClosureId* = int          ## numeric identity stamped on the JS function object
else:
  type ClosureId* = pointer

type
  Listener*[T] = object
    callback*: proc(event: T) {.closure.}
    priority*: int
    origProc*: ClosureId   # identity of the original (typed) listener, for removal
    origEnv*: ClosureId

proc newListener*[T](callback: proc(event: T) {.closure.}, priority: int = 0): Listener[T] =
  Listener[T](callback: callback, priority: priority)

when defined(js):
  # a closure is a plain JS function object: give each one a stable numeric id on first use
  proc procId*[T](p: proc(event: T) {.closure.}): ClosureId =
    {.emit: "if (!`p`.__nimuiFid) { window.__nimuiFidSeq = (window.__nimuiFidSeq || 0) + 1; `p`.__nimuiFid = window.__nimuiFidSeq; } `result` = `p`.__nimuiFid;".}
  proc envId*[T](p: proc(event: T) {.closure.}): ClosureId = 0
else:
  proc procId*[T](p: proc(event: T) {.closure.}): ClosureId = cast[pointer](rawProc(p))
  proc envId*[T](p: proc(event: T) {.closure.}): ClosureId = rawEnv(p)

proc sameClosure*[T](a, b: proc(event: T) {.closure.}): bool =
  procId(a) == procId(b) and envId(a) == envId(b)

proc `==`*[T](a, b: Listener[T]): bool =
  sameClosure(a.callback, b.callback)
