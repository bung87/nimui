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
import ../src/nimui/containers/table_view
import ../src/nimui/components/column
import ../src/nimui/components/vertical_scroll
import ../src/nimui/components/scroll
import ../src/nimui/containers/list_view
import ../src/nimui/util/variant
import ../src/nimui/events/ui_event
import ../src/nimui/data/data_source
import ../src/nimui/events/sort_event
import ../src/nimui/util/variant
import ../src/nimui/backend/app_impl
import ../src/nimui/backend/input_impl
import ../src/nimui/backend/component_impl
import ../src/nimui/events/ui_event
import ../src/nimui/data/data_source
import ../src/nimui/events/sort_event
import ../src/nimui/util/variant

import ../src/nimui/components/label
import ../src/nimui/components/text_field
import ../src/nimui/components/button
var keep: seq[string]
var targetWin: uint32 = 0     # window id the injected events are addressed to (0 = whichever is active)
proc injectMotion(x, y: float) =
  var e: sdl3.Event
  e.motion.`type` = EVENT_MOUSE_MOTION; e.motion.x = x; e.motion.y = y; e.motion.windowID = targetWin
  discard pushEvent(e)
proc injectButton(down: bool, x, y: float) =
  var e: sdl3.Event
  e.button.`type` = if down: EVENT_MOUSE_BUTTON_DOWN else: EVENT_MOUSE_BUTTON_UP
  e.button.button = 1; e.button.down = down; e.button.x = x; e.button.y = y; e.button.windowID = targetWin
  discard pushEvent(e)
proc injectText(s: string) =
  keep.add s
  var e: sdl3.Event
  e.text.`type` = EVENT_TEXT_INPUT
  e.text.text = keep[^1].cstring; e.text.windowID = targetWin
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
app.options.width = 340; app.options.height = 220
app.options.title = "nimui multi window"
var root: Component
app.init(proc() =
  root = fromString("""<vbox style="padding:10px;spacing:6px;"><button id="m1" text="Main button"/><textfield id="t1" width="200"/></vbox>""")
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
frames(8)
let mainWin = app.mainWindow()
check "one window at first", app.windows().len == 1
var w2: NativeWindow = nil
w2 = app.openWindow("Second", 320, 200, proc(w: NativeWindow) =
  let ui = fromString("""<vbox style="padding:10px;spacing:6px;"><button id="b2" text="Second button"/><textfield id="t2" width="200"/><label id="l2" text="hello"/></vbox>""")
  discard w.addComponent(ui))
check "second window opened", app.windows().len == 2 and w2 != nil
check "the main window is still the active one afterwards", app.currentWindow() == mainWin
frames(12)
let root2 = w2.windowScreen().rootComponents[0]
check "windows have separate screens", w2.windowScreen() != screen.instance()
check "each screen holds its own UI", screen.instance().rootComponents.len == 1 and w2.windowScreen().rootComponents.len == 1 and root2 != root
let b1 = findComponent[Button](root, "m1")
let b2 = findComponent[Button](root2, "b2")
let tf1 = findComponent[TextField](root, "t1")
let tf2 = findComponent[TextField](root2, "t2")
var c1 = 0; var c2 = 0
b1.registerEvent(EventClick, proc(e: MouseEvent) = inc c1)
b2.registerEvent(EventClick, proc(e: MouseEvent) = inc c2)
proc clickIn(win: NativeWindow, c: Component) =
  targetWin = win.windowId()
  let (cx, cy) = c.center()
  injectMotion(cx, cy); frames(2)
  injectButton(true, cx, cy); frames(2)
  injectButton(false, cx, cy); frames(3)
  targetWin = 0
clickIn(w2, b2)
check "click in the second window reaches its button only", c2 == 1 and c1 == 0, $c1 & "/" & $c2
clickIn(mainWin, b1)
check "click in the main window reaches its button only", c1 == 1 and c2 == 1, $c1 & "/" & $c2
check "screen.instance() is the main window's again", screen.instance().rootComponents[0] == root
# keyboard focus is per window
clickIn(w2, tf2)
targetWin = w2.windowId(); injectText("abc"); frames(4); targetWin = 0
check "text typed in the second window goes to its focused field", tf2.text == "abc" and tf1.text == "", tf2.text & "|" & tf1.text
clickIn(mainWin, tf1)
targetWin = mainWin.windowId(); injectText("xy"); frames(4); targetWin = 0
check "text typed in the main window goes to its field", tf1.text == "xy" and tf2.text == "abc", tf1.text & "|" & tf2.text
# the second window is rendered into its own frame buffer
check "second window has its own frame buffer", w2.image() != nil and w2.image().width > 100 and w2.image() != app.screenImage
w2.image().writeFile("/tmp/mw_second.png"); app.screenImage.writeFile("/tmp/mw_main.png")
# changing the second window's UI repaints only that window
var l2 = findComponent[Label](root2, "l2")
app.withWindow(w2, proc() = l2.text = "changed")
frames(6)
check "withWindow ran in the second window", l2.text == "changed"
# veto and close
w2.onCloseRequest = proc(): bool = false
var ev: sdl3.Event
ev.window.`type` = EVENT_WINDOW_CLOSE_REQUESTED; ev.window.windowID = w2.windowId()
discard pushEvent(ev); frames(4)
check "close request vetoed by onCloseRequest", app.windows().len == 2
w2.onCloseRequest = nil
discard pushEvent(ev); frames(4)
check "close request closes the second window", app.windows().len == 1
check "main window unaffected after the close", screen.instance().rootComponents[0] == root and app.currentWindow() == mainWin
clickIn(mainWin, b1)
check "main window still works", c1 == 2, $c1
# API close()
let w3 = app.openWindow("Third", 200, 120, nil)
frames(4)
check "third window", app.windows().len == 2
w3.close(); frames(4)
check "close() removes it", app.windows().len == 1
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
