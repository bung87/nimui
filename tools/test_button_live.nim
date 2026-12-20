import std/[strutils, options, times]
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
import ../src/nimui/constants/selection_mode
import ../src/nimui/backend/input_impl
import ../src/nimui/containers/table_view
import ../src/nimui/containers/list_view
import ../src/nimui/containers/list_view
import ../src/nimui/core/item_renderer as irMod
import ../src/nimui/components/color_picker
import ../src/nimui/components/calendar
import ../src/nimui/components/date_helpers
import ../src/nimui/components/text_field
import ../src/nimui/containers/calendar_view
import ../src/nimui/containers/side_bar
import ../src/nimui/components/slider
import ../src/nimui/components/button
import ../src/nimui/focus/focus_manager
import ../src/nimui/events/drag_event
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
app.options.width = 420; app.options.height = 200
var root: Component
app.init(proc() =
  root = fromString("<vbox style=\"padding:10px;spacing:10px\"><hbox style=\"spacing:10px\">" &
   "<button id=\"b\" text=\"Plain\" width=\"90\"/>" &
   "<button id=\"t\" text=\"Toggle\" toggle=\"true\" width=\"90\"/>" &
   "<button id=\"g1\" text=\"G1\" toggle=\"true\" componentGroup=\"grp\" width=\"60\"/>" &
   "<button id=\"g2\" text=\"G2\" toggle=\"true\" componentGroup=\"grp\" width=\"60\"/></hbox><hbox style=\"spacing:10px\">" &
   "<button id=\"r\" text=\"Repeat\" repeater=\"true\" repeatInterval=\"80\" width=\"90\"/>" &
   "<button id=\"e\" text=\"Ease\" repeater=\"true\" easeInRepeater=\"true\" repeatInterval=\"80\" width=\"90\"/>" &
   "<button id=\"p\" text=\"Pressed\" remainPressed=\"true\" width=\"90\"/></hbox></vbox>")
  discard screen.instance().addComponent(root))
proc frames(n: int) =
  for _ in 0 ..< n: app.frame(); delay(25)
proc holdMs(ms: int) =
  ## wall-clock hold (a frame's own cost used to be part of the wait; idle frames are now nearly free)
  let t0 = epochTime()
  while (epochTime() - t0) * 1000.0 < float(ms): app.frame(); delay(10)
proc key(code: uint32, sc: int, md: uint32 = 0) =
  injectKey(true, code, sc, md); frames(2)
  injectKey(false, code, sc, md); frames(2)
var failures = 0
proc check(name: string, ok: bool, info = "") =
  echo (if ok: "PASS  " else: "FAIL  "), name, (if info.len > 0: "  (" & info & ")" else: "")
  if not ok: inc failures
proc B(id: string): Button = Button(findComponent[Component](root, id))
proc ctr(c: Component): (float, float) =
  let (x, y) = c.screenXY()
  (x + c.width() / 2, y + c.height() / 2)
proc down(c: Component) =
  let (x, y) = c.ctr()
  injectMotion(x, y); frames(2)
  injectButton(true, x, y); frames(2)
proc up(c: Component) =
  let (x, y) = c.ctr()
  injectButton(false, x, y); frames(3)
proc clickC(c: Component) = c.down(); c.up()
frames(20)

# --- plain click
var clicks = 0
B("b").registerEvent(EventClick, proc(e: MouseEvent) = inc clicks)
let (bx, by) = B("b").ctr()
injectMotion(bx, by); frames(3)
check "hover class on mouse over", B("b").hasClass(":hover")
check "no :down before press", not B("b").hasClass(":down")
B("b").down()
check ":down while pressed", B("b").hasClass(":down")
check "press focuses the button", focus_manager.instance().focus == Component(B("b"))
B("b").up()
check "one click", clicks == 1, $clicks
check ":down cleared after release", not B("b").hasClass(":down")
check ":hover kept while the pointer is still over", B("b").hasClass(":hover")
injectMotion(380, 150); frames(4)
check "hover removed when the pointer leaves", not B("b").hasClass(":hover")

# --- press, drag away, release outside
clicks = 0
B("b").down()
injectMotion(380, 150); frames(3)
injectButton(false, 380, 150); frames(4)
check "release outside: no click", clicks == 0, $clicks
check "release outside: :down cleared by the screen mouse-up", not B("b").hasClass(":down")

# --- toggle
var changes = 0
B("t").registerEvent(EventChange, proc(e: UIEvent) = inc changes)
clickC(B("t"))
check "toggle: click selects", B("t").selected
check "toggle: selected shows :down", B("t").hasClass(":down")
check "toggle: Change fired once", changes == 1, $changes
clickC(B("t"))
check "toggle: second click deselects", not B("t").selected and not B("t").hasClass(":down")
check "toggle: Change fired again", changes == 2, $changes

# --- group
clickC(B("g1"))
check "group: g1 selected", B("g1").selected and not B("g2").selected
clickC(B("g2"))
check "group: selecting g2 deselects g1", B("g2").selected and not B("g1").selected
clickC(B("g2"))
check "group: clicking the selected one does not deselect it", B("g2").selected

# --- repeater
var rc = 0
B("r").registerEvent(EventClick, proc(e: MouseEvent) = inc rc)
B("r").down()
holdMs(500)       # held 500 ms
let held = rc
B("r").up()
check "repeater: fires repeatedly while held", held >= 3, $held
let after = rc
frames(10)
check "repeater: stops after release", rc == after, $rc & " vs " & $after
# --- ease-in repeater (starts slower)
var ec = 0
B("e").registerEvent(EventClick, proc(e: MouseEvent) = inc ec)
B("e").down()
holdMs(500)
let eHeld = ec
B("e").up()
check "ease-in repeater: fires while held, fewer than constant speed", eHeld >= 1 and eHeld <= held, $eHeld & " vs " & $held

# --- remainPressed
B("p").down()
injectMotion(380, 150); frames(4)
check "remainPressed: :down stays after the pointer leaves", B("p").hasClass(":down")
injectButton(false, 380, 150); frames(4)
check "remainPressed: released -> :down cleared by mouse up", not B("p").hasClass(":down")

# --- keyboard: ENTER/SPACE on a focused button
clicks = 0
B("b").focus = true; frames(3)
key(0x0D'u32, 40)       # RETURN
check "Enter on a focused button clicks it once", clicks == 1, $clicks
key(0x20'u32, 44)       # SPACE
check "Space also clicks", clicks == 2, $clicks
check ":down cleared after keyboard release", not B("b").hasClass(":down")
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
