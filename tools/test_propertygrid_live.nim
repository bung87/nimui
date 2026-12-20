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
import ../src/nimui/containers/horizontal_button_bar
import ../src/nimui/components/stepper
import ../src/nimui/components/option_stepper
import ../src/nimui/containers/horizontal_splitter
import ../src/nimui/containers/tree_view
import ../src/nimui/containers/collapsible
import ../src/nimui/components/drop_down
import ../src/nimui/containers/properties/property_grid
import ../src/nimui/containers/properties/property
import ../src/nimui/containers/properties/property_group
import ../src/nimui/components/text_field
import ../src/nimui/components/check_box
import ../src/nimui/components/number_stepper
import ../src/nimui/components/button
import ../src/nimui/containers/list_view
import ../src/nimui/containers/collapsible
import ../src/nimui/components/drop_down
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
import ../src/nimui/containers/collapsible
import ../src/nimui/components/drop_down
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
<vbox style="padding:8px; spacing:8px;">
<property-grid id="pg" width="360">
  <property-group id="g1" text="General">
    <property id="pName" label="Name" type="text" value="Widget"/>
    <property id="pVis" label="Visible" type="boolean" value="true"/>
    <property id="pCount" label="Count" type="number" value="5" min="0" max="10" step="1"/>
    <property id="pAct" label="Run" type="action" text="Go"/>
    <property id="pTog" label="Pinned" type="toggle" text="Pin"/>
  </property-group>
  <property-group id="g2" text="Style">
    <property id="pMode" label="Mode" type="list" value="Beta"><data><item text="Alpha"/><item text="Beta"/><item text="Gamma"/></data></property>
    <property id="pOpt" label="Align" type="options"><data><item id="l" text="Left"/><item id="c" text="Center"/></data></property>
  </property-group>
</property-grid>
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
let pg = findComponent[PropertyGrid](root, "pg")
proc prop(id: string): Property = findComponent[Property](root, id)
var gridChanges = 0
var lastRelated: Component = nil
pg.registerEvent(EventChange, proc(e: UIEvent) = inc gridChanges; lastRelated = e.relatedComponent)
var propChanges = 0
prop("pName").registerEvent(EventChange, proc(e: UIEvent) = inc propChanges)
let g1 = findComponent[Collapsible](root, "g1")
let g2 = findComponent[Collapsible](root, "g2")
check "top-level group expanded", not g1.collapsed
check "labels set", prop("pName").label == "Name" and prop("pCount").label == "Count"
# geometry: labels left half, editors right half, no overlap
let pn = prop("pName")
let lc = pn.labelContainer
let ed = pn.editor
check "editor created from type", ed != nil and ed of PropertyEditorText
check "label container left of editor", lc.screenXY()[0] + lc.width() <= ed.screenXY()[0] + 1, $lc.screenXY()[0] & "+" & $lc.width() & " vs " & $ed.screenXY()[0]
check "editor right half", abs(ed.width() - pn.width() / 2) < 4, $ed.width() & " of " & $pn.width()
check "rows stacked", prop("pVis").screenXY()[1] >= pn.screenXY()[1] + pn.height() - 1
# initial values
let tf = findComponent[TextField](ed, "")
check "text editor shows value", tf.text == "Widget", tf.text
check "boolean editor value", findComponent[CheckBox](prop("pVis").editor, "").selected
let ns = findComponent[NumberStepper](prop("pCount").editor, "")
check "number editor value", ns.pos == 5.0, $ns.pos
check "number editor max=10", ns.maxVal == some(10.0), $ns.maxVal
check "action editor text", findComponent[Button](prop("pAct").editor, "").text == "Go"
let ddd = findComponent[DropDown](prop("pMode").editor, "")
check "list editor shows Beta", findComponent[DropDown](prop("pMode").editor, "").selectedItem.toString() == "Beta", findComponent[DropDown](prop("pMode").editor, "").selectedItem.toString()
let optBar = findComponent[Component](prop("pOpt").editor, "")
check "options editor has a bar with 2 buttons", optBar != nil and optBar.childComponents.len == 2, $optBar.childComponents.len
# edit text via keyboard
let (tx, ty) = tf.center()
clickAt(tx, ty); frames(3)
ctrlKey('a'); frames(1)
injectText("Gadget"); frames(4)
check "typing changes property value", prop("pName").value.toString() == "Gadget", prop("pName").value.toString()
check "property Change fired", propChanges >= 1, $propChanges
check "grid Change fired", gridChanges >= 1, $gridChanges
check "grid change relatedComponent is the property", lastRelated == Component(prop("pName"))
# checkbox
let before = gridChanges
let cb = findComponent[CheckBox](prop("pVis").editor, "")
let (cx, cy) = cb.center()
clickAt(cx, cy); frames(4)
check "checkbox toggles property value", not prop("pVis").value.toBool()
check "checkbox change bubbles to grid", gridChanges > before
# number stepper increment via arrow: click right half
let inc = findComponent[Component](prop("pCount").editor, "stepper-inc")
if inc != nil:
  let (ix, iy) = inc.center()
  clickAt(ix, iy); frames(4)
  check "stepper increments to 6", ns.pos == 6.0, $ns.pos
  check "property value follows stepper", prop("pCount").value.toNumber() == 6.0, $prop("pCount").value.toNumber()
# action button
var acts = 0
prop("pAct").registerEvent(EventChange, proc(e: UIEvent) = inc acts)
let ab = findComponent[Button](prop("pAct").editor, "")
let (ax, ay) = ab.center()
clickAt(ax, ay); frames(4)
check "action click fires property Change", acts == 1, $acts
check "action value is the button text", prop("pAct").value.toString() == "Go", prop("pAct").value.toString()
# toggle
let tb = findComponent[Button](prop("pTog").editor, "")
let (bx, by) = tb.center()
clickAt(bx, by); frames(4)
check "toggle value true", prop("pTog").value.toBool()
# options: click "Center"
let cbtn = optBar.childComponents[1]
let (ox, oy) = cbtn.center()
clickAt(ox, oy); frames(4)
check "options click sets value", prop("pOpt").value.toString() == "Center", prop("pOpt").value.toString()
# list: choose Gamma through the dropdown
let ddl = findComponent[DropDown](prop("pMode").editor, "")
let (dlx, dly) = ddl.center()
clickAt(dlx, dly); frames(6)
check "list dropdown opens", ddl.dropDownOpen
# group collapse hides rows and shrinks the grid
let h0 = g1.height()
let hdr = findComponent[Component](g1, "collapsible-header")
let (hx, hy) = hdr.center()
clickAt(hx, hy); frames(8)
check "group collapses", g1.collapsed
check "collapsed group is shorter", g1.height() < h0, $g1.height() & " vs " & $h0
check "second group moved up", g2.screenXY()[1] <= g1.screenXY()[1] + g1.height() + 1
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
