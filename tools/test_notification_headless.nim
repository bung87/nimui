import std/[times, os, strutils]
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/notifications/notification_manager
import ../src/nimui/notifications/notification_data
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/screen_impl
applyCurrentTheme()
let scr = screen.instance()
scr.width = 420; scr.height = 480
let mgr = notification_manager.instance()
mgr.notificationDisplayDelayMs = 20
proc run(ms: int, label: string) =
  let t0 = epochTime()
  var frames = 0
  while epochTime() - t0 < float(ms) / 1000.0:
    let f0 = epochTime()
    pumpFrame(epochTime() * 1000.0)
    inc frames
    if epochTime() - f0 > 1.0: stderr.writeLine label & ": SLOW frame " & $(epochTime() - f0)
    sleep(10)
  stderr.writeLine label & ": frames=" & $frames
let n7 = mgr.addNotification(NotificationData(title: "Long", body: "line\n".repeat(60), expiryMs: -1))
run(1500, "added")
stderr.writeLine "n7 h=" & $n7.height() & " roots=" & $scr.rootComponents.len
mgr.clearNotifications()
stderr.writeLine "clear called"
run(3000, "after clear")
stderr.writeLine "roots=" & $scr.rootComponents.len
