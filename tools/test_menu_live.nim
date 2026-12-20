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
import ../src/nimui/containers/menus/menu_bar
import ../src/nimui/events/menu_event
import ../src/nimui/containers/menus/menu_check_box
import ../src/nimui/containers/list_view
import ../src/nimui/util/variant
import ../src/nimui/events/ui_event
import ../src/nimui/data/data_source
import ../src/nimui/backend/app_impl
import ../src/nimui/backend/input_impl
import ../src/nimui/backend/component_impl
import ../src/nimui/events/ui_event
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
app.options.width = 420; app.options.height = 300
app.options.title = "nimui menus"
var root: Component
app.init(proc() =
  root = fromString("""
<vbox width="420" height="300">
  <menubar id="mb" width="100%">
    <menu id="file" text="File">
      <menuitem id="new" text="New" shortcutText="Ctrl+N"/>
      <menuitem id="open" text="Open"/>
      <menuseparator/>
      <menucheckbox id="auto" text="Auto save"/>
      <menu id="recent" text="Recent">
        <menuitem id="r1" text="a.txt"/>
        <menuitem id="r2" text="b.txt"/>
      </menu>
    </menu>
    <menu id="edit" text="Edit">
      <menuitem id="cut" text="Cut"/>
      <menuitem id="copy" text="Copy"/>
    </menu>
  </menubar>
  <label text="content"/>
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
frames(8)
let mb = findComponent[MenuBar](root, "mb")
let fileMenu = findComponent[Menu](root, "file")
let editMenu = findComponent[Menu](root, "edit")
let b = mb.builderOf()
check "bar has two buttons", b.buttons.len == 2, $b.buttons.len
check "button text from menu", b.buttons[0].text == "File", b.buttons[0].text
var selected = ""
var opened = 0
var closed = 0
mb.registerEvent(EventMenuSelected, proc(e: MenuEvent) = selected = e.menuItem.id)
mb.registerEvent(EventMenuOpened, proc(e: MenuEvent) = inc opened)
mb.registerEvent(EventMenuClosed, proc(e: MenuEvent) = inc closed)
b.buttons[0].click(); frames(4)
check "click opens File menu", mb.barEvents.currentMenu == fileMenu and opened == 1
check "menu is on screen", onScreen(fileMenu) and fileMenu.hasClass("primary-menu")
app.screenImage.writeFile("/tmp/menu_open.png")
let recentItem = findComponent[Component](fileMenu, "recentItem", false)
check "submenu represented by expandable item", recentItem != nil and MenuItem(recentItem).expandable
let (rx, ry) = recentItem.center()
injectMotion(rx, ry); waitMs(600)
let recent = findComponent[Menu](root, "recent")
check "hovering Recent opens submenu", fileMenu.menuEvents.currentSubMenu == recent and onScreen(recent)
app.screenImage.writeFile("/tmp/menu_sub.png")
# move over a non-submenu item: submenu closes
let newItem = findComponent[Component](fileMenu, "new", false)
let (nx, ny) = newItem.center()
injectMotion(nx, ny - 2); waitMs(100)
injectMotion(nx, ny); waitMs(700)
check "leaving submenu item closes submenu", fileMenu.menuEvents.currentSubMenu.isNil
# hover Edit button while File open -> switches
let (ex, ey) = b.buttons[1].center()
injectMotion(ex, ey); frames(4)
check "hover Edit switches menu", mb.barEvents.currentMenu == editMenu
# pick Copy
let copyItem = findComponent[Component](editMenu, "copy", false)
let (cx, cy) = copyItem.center()
clickAt(cx, cy)
waitMs(400)
check "item click dispatches MenuSelected", selected == "copy", selected
check "menu closes after selection", mb.barEvents.currentMenu.isNil and not onScreen(editMenu)
check "closed event fired", closed >= 1, $closed
# reopen and click outside
b.buttons[0].click(); frames(4)
check "reopens File", mb.barEvents.currentMenu == fileMenu
clickAt(350, 250); waitMs(200)
check "outside click closes menu", mb.barEvents.currentMenu.isNil
# checkbox item toggles
b.buttons[0].click(); frames(4)
let auto = findComponent[MenuCheckBox](fileMenu, "auto", false)
let (ax, ay) = auto.center()
clickAt(ax + 40, ay)
waitMs(300)
check "menu checkbox toggled exactly once", auto.selected, $auto.selected
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
