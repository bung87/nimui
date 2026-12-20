## High-precision timer wrapping the engine loop / SDL timer.

type
  TimerImpl* = ref object of RootObj
    delayMs*: int
    stopped*: bool
    callback*: proc() {.closure.}
    lastTick*: float

proc newTimerImpl*(delayMs: int, callback: proc() {.closure.}): TimerImpl =
  TimerImpl(
    delayMs: delayMs,
    stopped: false,
    callback: callback,
    lastTick: 0.0
  )

method stop*(self: TimerImpl) {.base.} =
  self.stopped = true
