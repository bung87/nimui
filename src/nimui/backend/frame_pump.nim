## Frame pump shared by every backend: timers -> deferred calls -> validation (same order as the Kha frame),
## and `settle` for headless tests. Renderer independent.
import ../core/screen
import ../validation/validation_manager
import ../call_later
import ../util/timer

proc pumpFrame*(nowMs: float) =
  updateTimers(nowMs)
  processCallLaters()
  validation_manager.instance().process()

proc settle*(maxPasses: int = 20) =
  ## Run validation until nothing is pending.
  for _ in 0 ..< maxPasses:
    processCallLaters()
    validation_manager.instance().process()
    for r in screen.instance().rootComponents: r.syncComponentValidation(false)
