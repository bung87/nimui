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
app.options.title = "nimui table"
var root: Component
app.init(proc() =
  root = fromString("""<vbox style="padding:10px;">
<tableview width="280" height="130">
  <header>
    <column id="name" text="Name" width="110"/>
    <column id="age" text="Age" width="60"/>
    <column id="city" text="City" width="100" />
  </header>
  <data>
    <item name="Ann" age="31" city="Paris"/>
    <item name="Bob" age="27" city="Rome"/>
    <item name="Cyd" age="45" city="Oslo"/>
    <item name="Dee" age="19" city="Lima"/>
    <item name="Eli" age="52" city="Kyiv"/>
    <item name="Fay" age="38" city="Cairo"/>
  </data>
</tableview>
</vbox>
""")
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
check "table has header", not tv.header.isNil
check "datasource has 6 rows", tv.dataSource.size() == 6
var rows: seq[Component]
for c in findComponents[Component](tv, "", 4):
  if c of CompoundItemRenderer: rows.add c
check "compound rows created", rows.len >= 4, $rows.len
let (rx, ry) = rows[1].center()
clickAt(rx, ry)
check "row click selects index 1", tv.selectedIndex == 1, $tv.selectedIndex
check "selectedItem is Bob", tv.selectedItem.getField("name").toString() == "Bob"
# sort by age
let age = findComponent[Column](tv.header, "age", false)
age.sortable = true
var sorted = false
tv.registerEvent(EventSortChanged, proc(e: SortEvent) = sorted = true)
age.click()
frames(4)
check "sort event dispatched", sorted
check "ascending by age: first is Dee(19)", tv.dataSource.getItem(0).getField("name").toString() == "Dee", tv.dataSource.getItem(0).getField("name").toString()
age.click(); frames(4)
check "descending: first is Eli(52)", tv.dataSource.getItem(0).getField("name").toString() == "Eli"
# wheel scroll
let (wx, wy) = tv.center()
var we: sdl3.Event
we.wheel.`type` = EVENT_MOUSE_WHEEL; we.wheel.y = -3.0; we.wheel.mouse_x = wx; we.wheel.mouse_y = wy
injectMotion(wx, wy); frames(2)
discard pushEvent(we); frames(4)
let vs = findComponent[VerticalScroll](tv, "", false)
echo "  vscroll max=", (if vs.isNil: -1.0 else: vs.max), " pos=", (if vs.isNil: -1.0 else: vs.pos)
check "wheel scrolls table", tv.vscrollPos() > 0, $tv.vscrollPos()
app.screenImage.writeFile("/tmp/table_live.png")
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
