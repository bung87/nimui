import std/[strutils, options]
import pixie
import ../src/sdl3
import ../src/ui/core/component
import ../src/ui/core/screen
import ../src/ui/runtime_component_builder
import ../src/ui/components/text_field
import ../src/ui/components/number_stepper
import ../src/ui/components/text_area
import ../src/ui/components/button
import ../src/ui/components/stepper
import ../src/ui/components/option_stepper
import ../src/ui/containers/horizontal_splitter
import ../src/ui/containers/tree_view
import ../src/ui/containers/collapsible
import ../src/ui/containers/table_view
import ../src/ui/components/label
import ../src/ui/containers/scroll_view
import ../src/ui/components/horizontal_scroll
import ../src/ui/constants/scroll_mode
import ../src/ui/constants/scroll_policy
import ../src/ui/events/mouse_event
import ../src/ui/components/switch
import ../src/ui/containers/accordion
import ../src/ui/components/button
import ../src/ui/events/animation_event
import ../src/ui/constants/mouse_button
import ../src/ui/components/column
import ../src/ui/components/vertical_scroll
import ../src/ui/components/scroll
import ../src/ui/containers/list_view
import ../src/ui/util/variant
import ../src/ui/events/ui_event
import ../src/ui/data/data_source
import ../src/ui/events/sort_event
import ../src/ui/util/variant
import ../src/ui/backend/app_impl
import ../src/ui/backend/input_impl
import ../src/ui/backend/component_impl
import ../src/ui/events/ui_event
import ../src/ui/data/data_source
import ../src/ui/events/sort_event
import ../src/ui/util/variant

var keep: seq[string]
proc injectMotion(x, y: float) =
  var e: sdl3.Event
  e.motion.`type` = EVENT_MOUSE_MOTION; e.motion.x = x; e.motion.y = y
  discard pushEvent(e)
proc injectButton(down: bool, x, y: float, btn: uint8 = 1) =
  var e: sdl3.Event
  e.button.`type` = if down: EVENT_MOUSE_BUTTON_DOWN else: EVENT_MOUSE_BUTTON_UP
  e.button.button = btn; e.button.down = down; e.button.x = x; e.button.y = y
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
app.options.width = 200; app.options.height = 120
var root: Component
app.init(proc() =
  root = fromString("<vbox style=\"padding:10px\"><box id=\"b\" width=\"100\" height=\"40\" style=\"background-color:#ff0000\"/></vbox>")
  discard screen.instance().addComponent(root))
proc frames(n: int) =
  for _ in 0 ..< n: app.frame(); delay(25)
var failures = 0
proc check(name: string, ok: bool, info = "") =
  echo (if ok: "PASS  " else: "FAIL  "), name, (if info.len > 0: "  (" & info & ")" else: "")
  if not ok: inc failures
frames(20)
let b = findComponent[Component](root, "b")
var ends = 0
b.fadeOut(proc() = inc ends)
frames(1)
check "fadeOut: still visible at the start", not b.hidden and ends == 0
var mid = 1.0
for _ in 0 ..< 3:
  frames(1); mid = min(mid, b.opacity)
check "fadeOut: opacity drops during animation", mid < 1.0, $mid
frames(20)
check "fadeOut: hidden at the end", b.hidden
check "fadeOut: onEnd called exactly once", ends == 1, $ends
check "fadeOut: fade-out class removed", not b.hasClass("fade-out")
check "fadeOut: opacity restored", b.opacity == 1.0, $b.opacity
b.opacity = 0.0
var ends2 = 0
b.fadeIn(proc() = inc ends2)
frames(2)
check "fadeIn: shown at animation start", not b.hidden
frames(20)
check "fadeIn: onEnd exactly once", ends2 == 1, $ends2
check "fadeIn: fully opaque at the end", b.opacity == 1.0, $b.opacity
var ends3 = 0
b.fadeIn(proc() = inc ends3)       # already opaque: Haxe calls onEnd immediately
check "fadeIn on opaque component calls onEnd at once", ends3 == 1
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
