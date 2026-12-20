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

import ../src/nimui/events/item_event
import ../src/nimui/components/check_box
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
app.options.width = 340; app.options.height = 220
app.options.title = "nimui cell edit"
var root: Component
app.init(proc() =
  root = fromString("""<vbox style="padding:10px;">
<tableview id="grid" width="320" height="130">
  <header>
    <column id="name" text="Name" width="120"/>
    <column id="age" text="Age" width="60"/>
    <column id="ok" text="OK" width="60"/>
  </header>
  <item-renderer verticalAlign="center"><textfield id="name" width="100%"/></item-renderer>
  <item-renderer verticalAlign="center"><label id="age" width="100%"/></item-renderer>
  <item-renderer verticalAlign="center"><checkbox id="ok"/></item-renderer>
  <data>
    <item name="Ann" age="31" ok="false"/>
    <item name="Bob" age="27" ok="true"/>
    <item name="Cyd" age="45" ok="false"/>
  </data>
</tableview>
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
frames(8)
let tv = findComponent[TableView](root, "")
check "datasource has 3 rows", tv.dataSource.size() == 3
var changeEvents = 0
var lastIndex = -1
var lastId = ""
var lastName = ""
tv.registerEvent(EventItemComponentChangeEvent, proc(e: ItemEvent) =
  inc changeEvents; lastIndex = e.itemIndex; lastId = (if e.source.isNil: "" else: e.source.id)
  lastName = e.itemData.getField("name").toString())
var fields: seq[TextField]
for c in findComponents[TextField](tv, "", 6): fields.add c
check "a textfield per row cell", fields.len >= 3, $fields.len
check "cell shows the data", fields[0].text == "Ann" and fields[1].text == "Bob", fields[0].text & "|" & fields[1].text & "|" & fields[2].text
# nothing was edited yet: pushing the data into the cells must not count as an edit
check "no change events from the initial data push", changeEvents == 0, $changeEvents
# edit row 1 (Bob): click into the cell, select all, type
fields[1].click()
ctrlKey('a'); typeText("Rob")
check "datasource row 1 name updated", tv.dataSource.getItem(1).getField("name").toString() == "Rob", tv.dataSource.getItem(1).getField("name").toString()
check "other rows untouched", tv.dataSource.getItem(0).getField("name").toString() == "Ann" and tv.dataSource.getItem(2).getField("name").toString() == "Cyd"
check "component change event fired with row index and source id", changeEvents >= 1 and lastIndex == 1 and lastId == "name", $changeEvents & " idx=" & $lastIndex & " id=" & lastId
check "event carries the edited row data", lastName == "Rob", lastName
# a checkbox cell writes its boolean back too
var boxes: seq[CheckBox]
for c in findComponents[CheckBox](tv, "", 10): boxes.add c
check "a checkbox per row", boxes.len >= 3, $boxes.len
boxes[0].click()
check "checkbox edit written back", tv.dataSource.getItem(0).getField("ok").toString() == "true", tv.dataSource.getItem(0).getField("ok").toString()
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
