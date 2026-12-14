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
app.options.width = 300; app.options.height = 100
var root: Component
app.init(proc() =
  root = fromString("<hbox style=\"padding:10px;spacing:10px\"><switch id=\"s1\"/><switch id=\"s2\" selected=\"true\"/><switch id=\"s3\" text=\"Wifi\"/></hbox>")
  discard screen.instance().addComponent(root))
proc frames(n: int) =
  for _ in 0 ..< n: app.frame(); delay(25)
var failures = 0
proc check(name: string, ok: bool, info = "") =
  echo (if ok: "PASS  " else: "FAIL  "), name, (if info.len > 0: "  (" & info & ")" else: "")
  if not ok: inc failures
proc SW(id: string): Switch = Switch(findComponent[Component](root, id))
proc bg(s: Switch): int = s.buttonSub.style.backgroundColor.get(-1)
proc clickSw(s: Switch) =
  let (x, y) = s.screenXY()
  injectMotion(x + 10, y + 10); frames(2)
  injectButton(true, x + 10, y + 10); frames(2)
  injectButton(false, x + 10, y + 10)
frames(40)
let offBg = SW("s1").bg
check "s1 starts off: pos 0, not :selected", SW("s1").buttonSub.pos == 0.0 and not SW("s1").selected
check "s2 selected from XML: animates to pos 100", SW("s2").selected and SW("s2").buttonSub.pos == 100.0, $SW("s2").buttonSub.pos
check "s2 track colour differs from off colour", SW("s2").bg != offBg, $SW("s2").bg & " vs " & $offBg
check "s3 text creates label", not findComponent[Label](SW("s3"), "switch-label", false).isNil
check "s3 label text", findComponent[Label](SW("s3"), "switch-label", false).text == "Wifi"
var changes = 0
SW("s1").registerEvent(EventChange, proc(e: UIEvent) = inc changes)
clickSw(SW("s1")); frames(30)
check "click toggles on", SW("s1").selected
check "exactly one Change per toggle", changes == 1, $changes
check "knob animated to pos 100", SW("s1").buttonSub.pos == 100.0, $SW("s1").buttonSub.pos
check "track coloured after toggle on", SW("s1").bg == SW("s2").bg, $SW("s1").bg
clickSw(SW("s1")); frames(30)
check "click toggles off", not SW("s1").selected
check "Change fired again", changes == 2, $changes
check "knob animated back to pos 0", SW("s1").buttonSub.pos == 0.0, $SW("s1").buttonSub.pos
check "track colour restored", SW("s1").bg == offBg, $SW("s1").bg & " vs " & $offBg
SW("s3").selected = true; frames(30)
check "programmatic selected=true animates", SW("s3").buttonSub.pos == 100.0 and SW("s3").value.toBool
SW("s3").value = toVariant(false); frames(30)
check "value=false animates back", SW("s3").buttonSub.pos == 0.0 and not SW("s3").selected
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
