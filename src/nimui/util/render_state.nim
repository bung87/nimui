## Global "something may have changed on screen" flag. The backend frame loop only re-renders and presents
## when this is set (invalidation, input, timers, deferred calls), plus a short grace period and a heartbeat.
var gRenderDirty* = true
proc markDirty*() {.inline.} = gRenderDirty = true
