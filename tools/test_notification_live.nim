import std/[strutils, options]
import pixie
import ../src/nimui/sdl3
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/runtime_component_builder
import ../src/nimui/components/text_field
import ../src/nimui/components/number_stepper
import ../src/nimui/components/text_area
import ../src/nimui/components/button
import ../src/nimui/components/stepper
import ../src/nimui/components/option_stepper
import ../src/nimui/containers/horizontal_splitter
import ../src/nimui/containers/tree_view
import ../src/nimui/containers/collapsible
import ../src/nimui/components/drop_down
import ../src/nimui/notifications/notification_manager
import ../src/nimui/notifications/notification_type
import ../src/nimui/events/notification_event
import std/strutils
import ../src/nimui/components/button
import ../src/nimui/components/label
import ../src/nimui/containers/list_view
import ../src/nimui/core/item_renderer as irMod
import ../src/nimui/components/color_picker
import ../src/nimui/components/calendar
import ../src/nimui/components/date_helpers
import ../src/nimui/components/text_field
import ../src/nimui/containers/calendar_view
import ../src/nimui/containers/side_bar
import ../src/nimui/containers/box
import ../src/nimui/components/label
import ../src/nimui/util/color except fromString
from ../src/nimui/util/color import nil
import ../src/nimui/containers/list_view
import ../src/nimui/core/item_renderer as irMod
import ../src/nimui/util/variant
import ../src/nimui/events/ui_event
import std/[sequtils, strutils]
import ../src/nimui/data/data_source
import ../src/nimui/backend/app_impl
import ../src/nimui/backend/input_impl
import ../src/nimui/backend/component_impl
import ../src/nimui/events/ui_event
import std/[sequtils, strutils]
import ../src/nimui/data/data_source

var keep: seq[string]
proc injectMotion(x, y: float) =
  var e: sdl3.Event
  e.motion.`type` = EVENT_MOUSE_MOTION; e.motion.x = x; e.motion.y = y
  discard pushEvent(e)
proc injectButton(down: bool, x, y: float) =
  var e: sdl3.Event
  e.button.`type` = if down: EVENT_MOUSE_BUTTON_DOWN else: EVENT_MOUSE_BUTTON_UP
  e.button.button = 1; e.button.down = down; e.button.x = x; e.button.y = y
  discard pushEvent(e)
proc injectText(s: string) =
  keep.add s
  var e: sdl3.Event
  e.text.`type` = EVENT_TEXT_INPUT
  e.text.text = keep[^1].cstring
  discard pushEvent(e)
proc injectKey(down: bool, key: uint32, scancode: int, md: uint32 = 0) =
  var e: sdl3.Event
  e.key.`type` = if down: EVENT_KEY_DOWN else: EVENT_KEY_UP
  e.key.down = down
  e.key.key = key
  e.key.scancode = cast[type(e.key.scancode)](scancode)
  e.key.`mod` = cast[type(e.key.`mod`)](md)
  discard pushEvent(e)

let app = newAppImpl()
app.options.width = 420; app.options.height = 480
app.options.title = "nimui color popup"
var root: Component
app.init(proc() =
  root = fromString("""<vbox><label text="app"/></vbox>""")
  discard screen.instance().addComponent(root))
proc frames(n: int) =
  for _ in 0 ..< n: app.frame(); delay(8)
proc center(c: Component): (float, float) =
  let (x, y) = c.screenXY()
  (x + c.width() / 2, y + c.height() / 2)
proc clickAt(x, y: float) =
  injectMotion(x, y); frames(2)
  injectButton(true, x, y); frames(2)
  injectButton(false, x, y); frames(3)
proc click(c: Component, dx = 0.0) =
  let (x, y) = c.center()
  clickAt(x + dx, y)
proc typeText(s: string) = injectText(s); frames(3)
proc key(code: uint32, sc: int, md: uint32 = 0) =
  injectKey(true, code, sc, md); frames(2)
  injectKey(false, code, sc, md); frames(2)
const
  ctrl = 0x40'u32
  shift = 0x01'u32
proc backspace() = key(8, 42)
proc left(md: uint32 = 0) = key(0x40000050'u32, 80, md)
proc right(md: uint32 = 0) = key(0x4000004F'u32, 79, md)
proc home() = key(0x4000004A'u32, 74)
proc endk() = key(0x4000004D'u32, 77)
proc del() = key(127, 76)
proc ctrlKey(ch: char) = key(uint32(ch), 0, ctrl)

var failures = 0
proc check(name: string, ok: bool, info = "") =
  echo (if ok: "PASS  " else: "FAIL  "), name, (if info.len > 0: "  (" & info & ")" else: "")
  if not ok: inc failures
  stdout.flushFile()
proc onScreen(c: Component): bool = c in screen.instance().rootComponents
proc waitMs(ms: int) =
  for _ in 0 ..< (ms div 16 + 1): app.frame(); delay(16)
frames(10)

echo "root=", root != nil, " children=", (if root != nil: root.childComponents.len else: -1)
for c in root.childComponents: echo "  child ", c.id, " ", c.nodeName
let mgr = notification_manager.instance()
mgr.notificationDisplayDelayMs = 20
proc shown(): seq[Notification] =
  for r in screen.instance().rootComponents:
    if r of Notification: result.add Notification(r)
var shownEvents = 0
var hiddenEvents = 0
mgr.registerEvent(EventNotificationShown, proc(e: NotificationEvent) = inc shownEvents)
mgr.registerEvent(EventNotificationHidden, proc(e: NotificationEvent) = inc hiddenEvents)

# 1. plain notification with default expiry replaced by 1500 ms
let n1 = mgr.addNotification(NotificationData(title: "Hello", body: "First body", expiryMs: 1500))
waitMs(600); frames(4)
check "notification is on screen", n1 in shown(), $shown().len
check "title text", n1.titleLabel.text == "Hello"
check "body text", n1.bodyLabel.text == "First body"
check "SHOWN event fired", shownEvents == 1, $shownEvents
let (nx, ny) = n1.screenXY()
check "bottom-right placement", abs((nx + n1.width()) - (420 - 20)) < 3 and abs((ny + n1.height()) - (480 - 20)) < 3, $nx & "," & $ny & " " & $n1.width() & "x" & $n1.height()
check "fully visible", n1.opacity > 0.9, "field=" & $n1.opacity & " style=" & $n1.style.opacity & " custom=" & $(if n1.customStyleRaw.isNil: "nil" else: $n1.customStyle.opacity)
# 2. second notification stacks above
let n2 = mgr.addNotification(NotificationData(title: "Second", body: "Another", expiryMs: -1))
waitMs(900); frames(4)
check "second on screen", n2 in shown()
check "stack: newest at the bottom", n2.screenXY()[1] > n1.screenXY()[1], $n2.screenXY()[1] & " vs " & $n1.screenXY()[1]
check "stack spacing 10", abs((n1.screenXY()[1] + n1.height() + 10) - n2.screenXY()[1]) < 3, $(n2.screenXY()[1] - (n1.screenXY()[1] + n1.height()))
# 3. expiry removes n1 and restacks n2 to the bottom
waitMs(2200); frames(6)
check "expired notification removed", n1 notin shown(), $shown().len
check "HIDDEN event fired", hiddenEvents >= 1, $hiddenEvents
check "remaining one drops to the bottom", abs((n2.screenXY()[1] + n2.height()) - (480 - 20)) < 3, $n2.screenXY()[1]
check "expiry -1 never expires", n2 in shown()
# 4. close button
let cb = n2.closeBtn
let (cx, cy) = cb.center()
var clicksOnBtn = 0
var clicksOnN2 = 0
cb.registerEvent(EventClick, proc(e: MouseEvent) = inc clicksOnBtn)
n2.registerEvent(EventClick, proc(e: MouseEvent) = inc clicksOnN2)
clickAt(cx, cy); waitMs(700); frames(4)
check "close button removes the notification", n2 notin shown(), $shown().len & " btn " & $cb.screenXY() & " " & $cb.width() & "x" & $cb.height() & " click " & $cx & "," & $cy & " btnClicks=" & $clicksOnBtn & " n2Clicks=" & $clicksOnN2
# 5. actions: callback returning false keeps it open, true closes
var acted = 0
var keepOpen = true
let act = NotificationActionData(text: "Undo", callback: proc(a: NotificationActionData): bool =
  inc acted
  not keepOpen)
let n3 = mgr.addNotification(NotificationData(title: "Action", body: "With button", actions: @[act]))
waitMs(700); frames(4)
check "action notification shown", n3 in shown()
check "actions footer visible", not n3.actionsFooter.hidden
check "one action button", n3.actionsContainer.childComponents.len == 1
let ab = n3.actionsContainer.childComponents[0]
let (ax, ay) = ab.center()
clickAt(ax, ay); frames(5)
check "action callback ran", acted == 1, $acted
check "callback false keeps it open", n3 in shown()
keepOpen = false
clickAt(ax, ay); waitMs(700); frames(4)
check "callback true closes it", n3 notin shown(), $acted
# default expiry for non-action is 3000, actions never
check "actions => no default expiry", n3.notificationData.expiryMs == -1, $n3.notificationData.expiryMs
# 6. typed styling
let n4 = mgr.addNotification(NotificationData(title: "Err", body: "bad", `type`: NotificationType.Error, expiryMs: -1))
waitMs(700); frames(3)
check "error type adds classes", n4.hasClass("error") and n4.hasClass("red-notification")
# 7. max + clear
mgr.maxNotifications = 2
let n5 = mgr.addNotification(NotificationData(title: "5", body: "x", expiryMs: -1)); waitMs(700)
let n6 = mgr.addNotification(NotificationData(title: "6", body: "x", expiryMs: -1)); waitMs(900); frames(4)
check "maxNotifications limits what is shown", shown().len <= 2, $shown().len
mgr.maxNotifications = -1
mgr.clearNotifications(); waitMs(1500); frames(6)
check "clearNotifications removes all", shown().len == 0, $shown().len
# 8. long body is clamped to 300
let longBody = "line\n".repeat(60)
let n7 = mgr.addNotification(NotificationData(title: "Long", body: longBody, expiryMs: -1))
waitMs(900); frames(4)
check "tall notification clamped to 300", n7.height() <= 300.5, $n7.height()
mgr.clearNotifications(); waitMs(1200); frames(4)
check "tall notification is removed (scrollview teardown)", shown().len == 0, $shown().len
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
