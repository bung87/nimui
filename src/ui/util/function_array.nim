## Priority-sorted collection of callbacks.

import ./listener

type
  FunctionArray*[T] = ref object
    listeners*: seq[Listener[T]]

proc newFunctionArray*[T](): FunctionArray[T] =
  FunctionArray[T](listeners: @[])

proc len*[T](self: FunctionArray[T]): int {.inline.} =
  self.listeners.len

proc push*[T](self: FunctionArray[T], callback: proc(event: T) {.closure.}, priority: int = 0): int =
  let l = newListener[T](callback, priority)
  for i in 0 ..< self.listeners.len:
    if self.listeners[i].priority < priority:
      self.listeners.insert(l, i)
      return i
  self.listeners.add(l)
  self.listeners.len - 1

proc pushWithId*[T](self: FunctionArray[T], callback: proc(event: T) {.closure.}, priority: int,
                    origProc, origEnv: ClosureId): int =
  var l = newListener[T](callback, priority)
  l.origProc = origProc
  l.origEnv = origEnv
  for i in 0 ..< self.listeners.len:
    if self.listeners[i].priority < priority:
      self.listeners.insert(l, i)
      return i
  self.listeners.add(l)
  self.listeners.len - 1

proc indexOf*[T](self: FunctionArray[T], callback: proc(event: T) {.closure.}): int =
  for i in 0 ..< self.listeners.len:
    if sameClosure(self.listeners[i].callback, callback):
      return i
  -1

proc remove*[T](self: FunctionArray[T], callback: proc(event: T) {.closure.}): bool =
  let idx = self.indexOf(callback)
  if idx != -1:
    self.listeners.delete(idx)
    return true
  false

proc contains*[T](self: FunctionArray[T], callback: proc(event: T) {.closure.}): bool {.inline.} =
  self.indexOf(callback) != -1

proc get*[T](self: FunctionArray[T], index: int): proc(event: T) {.closure.} =
  self.listeners[index].callback

proc clear*[T](self: FunctionArray[T]) {.inline.} =
  self.listeners.setLen(0)

proc copy*[T](self: FunctionArray[T]): FunctionArray[T] =
  result = newFunctionArray[T]()
  result.listeners = self.listeners
