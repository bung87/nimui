## Standard asynchronous timer and delayed callback invocation.

import ./render_state
import ../backend/timer_impl
export timer_impl

type
  Timer* = ref object of TimerImpl

var gActiveTimers: seq[Timer] = @[]

proc newTimer*(delayMs: int, callback: proc() {.closure.}): Timer =
  result = Timer(
    delayMs: delayMs,
    stopped: false,
    callback: callback
  )
  gActiveTimers.add(result)

proc delay*(fn: proc() {.closure.}, timeMs: int): Timer =
  var t: Timer
  t = newTimer(timeMs, proc() =
    t.stop()
    fn()
  )
  t

proc updateTimers*(currentTimeMs: float) =
  ## Invoked by the main application frame loop to fire ready timers.
  for i in countdown(gActiveTimers.len - 1, 0):
    let t = gActiveTimers[i]
    if t.stopped:
      gActiveTimers.delete(i)
      continue
    if t.lastTick == 0.0:
      t.lastTick = currentTimeMs
    elif currentTimeMs - t.lastTick >= float(t.delayMs):
      t.lastTick = currentTimeMs
      markDirty()
      t.callback()
