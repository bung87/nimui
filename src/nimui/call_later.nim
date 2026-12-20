import ./util/render_state
## Queues callbacks to run before the next frame rendering cycle.

import ./backend/call_later_impl

var gPendingCallbacks: seq[proc() {.closure.}] = @[]

proc callLater*(fn: proc() {.closure.}) =
  gPendingCallbacks.add(fn)

proc processCallLaters*() =
  ## Dispatches all queued deferred procedures.
  if gPendingCallbacks.len == 0:
    return
  markDirty()
  let callbacks = gPendingCallbacks
  gPendingCallbacks = @[]
  for cb in callbacks:
    cb()
