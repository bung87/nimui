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
import ../src/nimui/tooltips/tooltip_manager
import ../src/nimui/tooltips/tooltip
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
  root = fromString("""
<vbox style="padding:20px; spacing:30px;">
  <button id="b1" text="Hover me" tooltip="First tip"/>
  <button id="b2" text="Disabled" tooltip="Never shown" disabled="true"/>
  <button id="b3" text="Far right" tooltip="Right edge tip" horizontalAlign="right"/>
</vbox>""")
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
proc onScreen(c: Component): bool = c in screen.instance().rootComponents
proc waitMs(ms: int) =
  for _ in 0 ..< (ms div 16 + 1): app.frame(); delay(16)
frames(10)

echo "root=", root != nil, " children=", (if root != nil: root.childComponents.len else: -1)
for c in root.childComponents: echo "  child ", c.id, " ", c.nodeName
let mgr = tooltip_manager.instance()
mgr.defaultDelay = 700
mgr.fade = false
proc tipShown(): ToolTip =
  for r in screen.instance().rootComponents:
    if r of ToolTip and not r.hidden: return ToolTip(r)
  nil
let b1 = findComponent[Button](root, "b1")
let b2 = findComponent[Button](root, "b2")
let b3 = findComponent[Button](root, "b3")
let (x1, y1) = b1.center()
injectMotion(x1, y1); frames(3)
check "tooltip not shown immediately", tipShown() == nil
waitMs(100)
check "not shown before the delay", tipShown() == nil
waitMs(900); frames(3)
let tip = tipShown()
check "tooltip shown after delay", tip != nil
if tip != nil:
  let lbl = findComponent[Label](tip, "text")
  check "tooltip text from `tooltip` attr", lbl != nil and lbl.text == "First tip", (if lbl != nil: lbl.text else: "nil")
  let (tx, ty) = tip.screenXY()
  check "tooltip placed near mouse (right/below)", tx >= x1 and ty >= y1, $tx & "," & $ty & " mouse " & $x1 & "," & $y1
  check "tooltip on screen", tx >= 0 and ty >= 0 and tx + tip.width() <= 420 and ty + tip.height() <= 480
  check "tooltip is top-most root", screen.instance().rootComponents[^1] == Component(tip)
# mouse move inside keeps it; follow off
injectMotion(x1 + 3, y1 + 2); frames(3)
check "stays while moving inside", tipShown() != nil
# leaving hides it
injectMotion(400, 460); frames(4)
check "leaving hides tooltip", tipShown() == nil
# moving restarts the timer
injectMotion(x1, y1); frames(2)
waitMs(100)
injectMotion(x1 + 2, y1); frames(2)
waitMs(100)
check "mouse move restarts the delay", tipShown() == nil
waitMs(900); frames(3)
check "shown after a still period", tipShown() != nil
# mouse down hides
clickAt(x1, y1); frames(4)
check "mouse down hides tooltip", tipShown() == nil
# disabled never shows
injectMotion(400, 460); frames(2)
let (x2, y2) = b2.center()
injectMotion(x2, y2); frames(2)
waitMs(900); frames(3)
check "disabled component shows no tooltip", tipShown() == nil
# edge flip: far right button
injectMotion(400, 460); frames(2)
let (x3, y3) = b3.center()
injectMotion(x3, y3); frames(2)
waitMs(900); frames(3)
let tip3 = tipShown()
check "edge tooltip shown", tip3 != nil
if tip3 != nil:
  let (ex, ey) = tip3.screenXY()
  check "edge tooltip flipped inside the window", ex >= 0 and ex + tip3.width() <= 420, $ex & "+" & $tip3.width()
injectMotion(400, 5); frames(3)
# region tooltip
let region = mgr.registerTooltipRegion(ToolTipRegionOptions(tipData: toVariant("Region tip"), left: 300, top: 300, width: 80, height: 60))
injectMotion(10, 10); frames(2)
injectMotion(330, 330); frames(2)
waitMs(900); frames(3)
let tipR = tipShown()
check "region tooltip shown", tipR != nil
if tipR != nil:
  check "region tooltip text", findComponent[Label](tipR, "text").text == "Region tip", findComponent[Label](tipR, "text").text
injectMotion(10, 10); frames(4)
check "leaving the region hides it", tipShown() == nil
mgr.unregisterTooltipRegion(region)
# showToolTipAt
mgr.showToolTipAt(100, 200, ToolTipOptions(tipData: toVariant("Manual")))
waitMs(100); frames(3)
let tipM = tipShown()
check "showToolTipAt shows", tipM != nil and findComponent[Label](tipM, "text").text == "Manual"
if tipM != nil:
  let (mx, my) = tipM.screenXY()
  check "showToolTipAt position (margins applied)", mx >= 100 and my >= 200 and mx < 130 and my < 240, $mx & "," & $my
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
