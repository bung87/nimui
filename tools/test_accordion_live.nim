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
import ../src/nimui/components/label
import ../src/nimui/containers/scroll_view
import ../src/nimui/components/horizontal_scroll
import ../src/nimui/constants/scroll_mode
import ../src/nimui/constants/scroll_policy
import ../src/nimui/events/mouse_event
import ../src/nimui/components/switch
import ../src/nimui/containers/accordion
import ../src/nimui/components/button
import ../src/nimui/events/animation_event
import ../src/nimui/constants/mouse_button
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
app.options.width = 300; app.options.height = 260
var root: Component
app.init(proc() =
  root = fromString("<accordion id=\"acc\" width=\"240\" height=\"220\"><vbox id=\"p1\" text=\"Page One\" style=\"padding:5px\"><label text=\"Content of one\"/></vbox><vbox id=\"p2\" text=\"Page Two\" style=\"padding:5px\"><label text=\"Content of two\"/></vbox><vbox id=\"p3\" text=\"Page Three\"><label text=\"Three\"/></vbox></accordion>")
  discard screen.instance().addComponent(root))
proc frames(n: int) =
  for _ in 0 ..< n: app.frame(); delay(25)
var failures = 0
proc check(name: string, ok: bool, info = "") =
  echo (if ok: "PASS  " else: "FAIL  "), name, (if info.len > 0: "  (" & info & ")" else: "")
  if not ok: inc failures
let acc = Accordion(root)
proc page(id: string): Component = findComponent[Component](root, id)
proc btn(id: string): Component = findComponent[Component](root, id & "Button")
proc clickC(c: Component) =
  let (x, y) = c.screenXY()
  injectMotion(x + 20, y + 10); frames(2)
  injectButton(true, x + 20, y + 10); frames(2)
  injectButton(false, x + 20, y + 10)
frames(30)
check "pageIndex starts at 0", acc.pageIndex == 0
check "page one visible, others hidden", not page("p1").hidden and page("p2").hidden and page("p3").hidden
check "buttons got ids from page ids", not btn("p1").isNil and not btn("p2").isNil
var changes, starts, ends = 0
acc.registerEvent(EventChange, proc(e: UIEvent) = inc changes)
acc.registerEvent(EventAnimationStart, proc(e: AnimationEvent) = inc starts)
acc.registerEvent(EventAnimationEnd, proc(e: AnimationEvent) = inc ends)
clickC(btn("p2")); frames(6)
check "page two becomes visible at once", not page("p2").hidden
check "page one has :collapsed, page two :expanded", page("p1").hasClass(":collapsed") and page("p2").hasClass(":expanded")
frames(30)
check "pageIndex == 1", acc.pageIndex == 1
check "one Change event", changes == 1, $changes
check "page two fully opaque and tall", page("p2").opacity == 1.0 and page("p2").height() > 60.0, $page("p2").opacity & " h=" & $page("p2").height()
check "page one hidden after collapse animation", page("p1").hidden
check "animation start/end forwarded to accordion", starts >= 1 and ends >= 1, $starts & "/" & $ends
check "selectedPage is page two", acc.selectedPage == page("p2")
check "button two selected, one not", Button(btn("p2")).selected and not Button(btn("p1")).selected
clickC(btn("p2")); frames(20)
check "clicking the open page's button keeps it open", acc.pageIndex == 1 and Button(btn("p2")).selected and not page("p2").hidden
clickC(btn("p1")); frames(40)
check "back to page one", acc.pageIndex == 0 and not page("p1").hidden and page("p2").hidden
acc.pageIndex = 2; frames(40)
check "programmatic pageIndex=2", not page("p3").hidden and page("p1").hidden and page("p2").hidden
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
