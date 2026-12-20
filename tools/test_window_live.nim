import std/[strutils, options]
import pixie except Image
import ../src/nimui/sdl3 except Window, WindowEvent
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/runtime_component_builder
import ../src/nimui/backend/app_impl
import ../src/nimui/backend/input_impl
import ../src/nimui/backend/component_impl
import ../src/nimui/containers/windows/window
import ../src/nimui/containers/windows/window_list
import ../src/nimui/components/image
import ../src/nimui/components/label
import ../src/nimui/events/ui_event

proc injectMotion(x, y: float) =
  var e: sdl3.Event
  e.motion.`type` = EVENT_MOUSE_MOTION; e.motion.x = x; e.motion.y = y
  discard pushEvent(e)
proc injectButton(down: bool, x, y: float) =
  var e: sdl3.Event
  e.button.`type` = if down: EVENT_MOUSE_BUTTON_DOWN else: EVENT_MOUSE_BUTTON_UP
  e.button.button = 1; e.button.down = down; e.button.x = x; e.button.y = y
  discard pushEvent(e)

let app = newAppImpl()
app.options.width = 520; app.options.height = 360
app.options.title = "nimui windows"
var w1, w2: Window
var wl: WindowList
app.init(proc() =
  wl = newWindowList()
  wl.percentWidth = some(100.0)
  wl.top = 330
  wl.height = 30
  discard screen.instance().addComponent(wl))

proc frames(n: int) =
  for _ in 0 ..< n: app.frame(); delay(30)
proc center(c: Component): (float, float) =
  let (x, y) = c.screenXY()
  (x + c.width() / 2, y + c.height() / 2)
proc clickAt(x, y: float) =
  injectMotion(x, y); frames(2)
  injectButton(true, x, y); frames(2)
  injectButton(false, x, y); frames(3)
proc dragFrom(x, y, dx, dy: float) =
  injectMotion(x, y); frames(2)
  injectButton(true, x, y); frames(2)
  for i in 1 .. 4:
    injectMotion(x + dx * float(i) / 4, y + dy * float(i) / 4); frames(2)
  injectButton(false, x + dx, y + dy); frames(3)

var failures = 0
proc check(name: string, ok: bool, info = "") =
  echo (if ok: "PASS  " else: "FAIL  "), name, (if info.len > 0: "  (" & info & ")" else: "")
  if not ok: inc failures

frames(4)
w1 = newWindow("First")
w1.width = 240; w1.height = 150
w1.resizable = true
discard w1.addComponent(newLabel("window one content"))
w2 = newWindow("Second")
w2.width = 220; w2.height = 130
discard w2.addComponent(newLabel("window two"))
let wm = window.instance()
var events: seq[string]
wm.registerEvent(EventWindowAdded, proc(e: WindowEvent) = events.add "added")
wm.registerEvent(EventWindowActivated, proc(e: WindowEvent) = events.add "activated")
wm.registerEvent(EventWindowMinimized, proc(e: WindowEvent) = events.add "minimized")
wm.registerEvent(EventWindowMaximized, proc(e: WindowEvent) = events.add "maximized")
wm.registerEvent(EventWindowRestored, proc(e: WindowEvent) = events.add "restored")
wm.registerEvent(EventWindowClosed, proc(e: WindowEvent) = events.add "closed")
wm.addWindow(w1)
wm.addWindow(w2)
w2.left = 200; w2.top = 40
frames(8)
check "windows added to screen", w1 in screen.instance().rootComponents and w2 in screen.instance().rootComponents
check "window title", w1.title == "First", w1.title
check "second is top most", wm.topMostWindow == w2
check "events fired", "added" in events and "activated" in events, events.join(",")
check "window list has two items", wl.openWindows.childComponents.len == 2, $wl.openWindows.childComponents.len
app.screenImage.writeFile("/tmp/win_a.png")
# drag w1 by its title
let b1 = w1.builderOf()
let (tx, ty) = b1.title.titleLabel.center()
let l0 = w1.left; let t0 = w1.top
dragFrom(tx, ty, 60, 40)
check "drag moves window", abs((w1.left - l0) - 60) < 3 and abs((w1.top - t0) - 40) < 3, $(w1.left - l0) & "," & $(w1.top - t0)
check "dragging activates window", wm.topMostWindow == w1
# resize from bottom-right corner
let w0 = w1.width(); let h0 = w1.height()
let (rx, ry) = (w1.screenLeft() + w1.width() - 3, w1.screenTop() + w1.height() - 3)
injectMotion(rx, ry); frames(3)
dragFrom(rx, ry, 40, 25)
check "resize from corner", w1.width() > w0 + 30 and w1.height() > h0 + 15, $w1.width() & "x" & $w1.height()
# maximize
let maxBtn = findComponent[Image](Component(w1), "windowMaximizeButton")
check "maximize button exists", not maxBtn.isNil
let (mx, my) = maxBtn.center()
clickAt(mx, my)
check "maximize window", w1.maximized and w1.width() == screen.instance().width, $w1.width()
let (mx2, my2) = findComponent[Image](Component(w1), "windowMaximizeButton").center()
clickAt(mx2, my2)
check "restore window", not w1.maximized and w1.width() < screen.instance().width, $w1.width()
# minimize
wm.bringToFront(w2); frames(3)
let minBtn = findComponent[Image](Component(w2), "windowMinimizeButton")
let (nx, ny) = minBtn.center()
clickAt(nx, ny)
check "minimize hides window", w2.minimized and w2.hidden
# taskbar: item for the minimised window restores it
var item2: WindowListItem
for c in wl.openWindows.childComponents:
  if WindowListItem(c).relatedWindow == w2: item2 = WindowListItem(c)
check "taskbar item exists for w2", item2 != nil
let (ix, iy) = item2.center()
clickAt(ix, iy)
check "taskbar click restores minimised window", not w2.minimized and not w2.hidden
check "taskbar click activates window", wm.topMostWindow == w2 and item2.selected
# close w1 through its taskbar close button
let item1 = WindowListItem(wl.openWindows.childComponents[0])
check "first item belongs to w1", item1.relatedWindow == w1
let tbClose = findComponent[Image](Component(item1), "window-list-close-button")
let (tcx, tcy) = tbClose.center()
clickAt(tcx, tcy); frames(4)
check "taskbar close button closes window", w1 notin screen.instance().rootComponents
w1 = newWindow("Third")
w1.width = 200; w1.height = 100
wm.addWindow(w1)
w1.left = 30; w1.top = 30
frames(6)
# close w1
let closeBtn = findComponent[Image](Component(w1), "windowCloseButton")
let (cx, cy) = closeBtn.center()
clickAt(cx, cy); frames(4)
check "close removes window", w1 notin screen.instance().rootComponents
check "closed event + list item removed", "closed" in events and wl.openWindows.childComponents.len == 1
app.screenImage.writeFile("/tmp/win_b.png")
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
