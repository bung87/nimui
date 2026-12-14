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
import ../src/ui/components/drop_down
import ../src/ui/components/pickers/menu_item_picker
import ../src/ui/containers/menus/menu
import ../src/ui/containers/menus/menu_item
import ../src/ui/events/menu_event
import ../src/ui/components/image as imgMod
import ../src/ui/components/color_picker
import ../src/ui/components/calendar
import ../src/ui/components/date_helpers
import ../src/ui/components/text_field
import ../src/ui/containers/calendar_view
import ../src/ui/containers/side_bar
import ../src/ui/containers/box
import ../src/ui/components/label
import ../src/ui/util/color except fromString
from ../src/ui/util/color import nil
import ../src/ui/components/image as imgMod
import ../src/ui/util/variant
import ../src/ui/events/ui_event
import std/[sequtils, strutils]
import ../src/ui/data/data_source
import ../src/ui/backend/app_impl
import ../src/ui/backend/input_impl
import ../src/ui/backend/component_impl
import ../src/ui/events/ui_event
import std/[sequtils, strutils]
import ../src/ui/data/data_source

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
<vbox style="padding:8px; spacing:8px;">
  <menuitempicker id="mp" width="200" text="Choose..."><data>
    <item id="a" text="Alpha" icon="haxeui-core/styles/shared/check-blue.png" useIcon="true"/>
    <item id="b" text="Beta" useText="true"/>
    <item type="separator"/>
    <item id="c" text="Gamma"/></data></menuitempicker>
</vbox>""")
  discard screen.instance().addComponent(root))
proc frames(n: int) =
  for _ in 0 ..< n: app.frame(); delay(30)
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
let mp = findComponent[MenuItemPicker](root, "mp")
var changes = 0
var related: Component = nil
mp.registerEvent(EventChange, proc(e: UIEvent) = inc changes; related = e.relatedComponent)
check "renderer shows initial text", findComponent[Component](mp, "itemText").text == "Choose...", findComponent[Component](mp, "itemText").text
let (mx, my) = mp.screenXY()
block:
  let b = MenuItemPickerBuilder(mp.compositeBuilder)
  echo "DBG panel nil=", b.panel.isNil, " menu nil=", b.menu.isNil, " renderer nil=", b.renderer.isNil, " children=", mp.childComponents.len, " menukids=", (if b.menu.isNil: -1 else: b.menu.childComponents.len)
clickAt(mx + 30, my + 10); frames(6)
check "click opens pmenu panel", mp.isPanelOpen
let pmenu = findComponent[Menu](Component(screen.instance().rootComponents[^1]), "primaryPickerMenu")
check "primary pmenu present", pmenu != nil
check "pmenu has 4 children (3 items + separator)", pmenu.childComponents.len == 4, $pmenu.childComponents.len
let (ux, uy) = pmenu.screenXY()
check "pmenu opens under the picker", uy >= my + mp.height() - 1, $uy & " vs " & $(my + mp.height())
check "pmenu on screen", ux >= 0 and ux + pmenu.width() <= 420 and uy + pmenu.height() <= 480
let beta = pmenu.childComponents[1]
let (bx, by) = beta.center()
clickAt(bx, by); frames(6)
check "selection fires Change", changes == 1, $changes
check "relatedComponent is the pmenu item", related != nil and related.text == "Beta"
check "useText sets picker text", findComponent[Component](mp, "itemText").text == "Beta", findComponent[Component](mp, "itemText").text
check "panel closes", not mp.isPanelOpen
# item without useText does not change text
clickAt(mx + 30, my + 10); frames(6)
let menu2 = findComponent[Menu](Component(screen.instance().rootComponents[^1]), "primaryPickerMenu")
let gamma = menu2.childComponents[3]
let (gx, gy) = gamma.center()
clickAt(gx, gy); frames(6)
check "plain item fires Change", changes == 2, $changes
check "plain item leaves text alone", findComponent[Component](mp, "itemText").text == "Beta"
# useIcon
clickAt(mx + 30, my + 10); frames(6)
let menu3 = findComponent[Menu](Component(screen.instance().rootComponents[^1]), "primaryPickerMenu")
let alpha = menu3.childComponents[0]
let (ax, ay) = alpha.center()
clickAt(ax, ay); frames(6)
check "useIcon sets picker icon", not mp.icon.isNull and mp.icon.toString().endsWith("check-blue.png"), mp.icon.toString()
check "itemIcon shows resource", findComponent[imgMod.Image](mp, "itemIcon").resource.toString().endsWith("check-blue.png")
# showText=false clears
mp.showText = false; frames(2)
check "showText=false clears label", findComponent[Component](mp, "itemText").text == ""
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
