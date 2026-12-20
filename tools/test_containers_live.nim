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
import ../src/nimui/util/variant
import ../src/nimui/events/ui_event
import ../src/nimui/backend/app_impl
import ../src/nimui/backend/input_impl
import ../src/nimui/backend/component_impl
import ../src/nimui/events/ui_event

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
app.options.width = 420; app.options.height = 420
app.options.title = "nimui containers"
var root: Component
var tv: TreeView
proc obj(text: string): Variant =
  result = newObjectVariant()
  result.setField("text", toVariant(text))
app.init(proc() =
  root = fromString("""
<vbox style="padding: 10px; spacing: 8px;">
  <horizontal-splitter id="sp" width="300" height="60">
    <box id="pa" width="50%" height="100%" style="background-color:#fdd"/>
    <box id="pb" width="50%" height="100%" style="background-color:#dfd"/>
  </horizontal-splitter>
  <stepper id="st" pos="2" min="0" max="5"/>
  <option-stepper id="os"><data><item text="One"/><item text="Two"/><item text="Three"/></data></option-stepper>
  <collapsible id="co" text="Section" width="200"><label text="inside content"/></collapsible>
</vbox>""")
  tv = newTreeView()
  tv.width = 200; tv.height = 120
  let a = tv.addNode(obj("root A"))
  discard a.addNode(obj("child A-1"))
  discard tv.addNode(obj("root B"))
  discard root.addComponent(tv)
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
let sp = findComponent[HorizontalSplitter](root, "sp")
let pa = findComponent[Component](root, "pa")
let pb = findComponent[Component](root, "pb")
let w0 = pa.width()
let wb0 = pb.width()
check "splitter has gripper", sp.childComponents.len == 3, $sp.childComponents.len
let g = sp.childComponents[1]
let (gx, gy) = g.center()
injectMotion(gx, gy); frames(2)
injectButton(true, gx, gy); frames(2)
injectMotion(gx + 20, gy); frames(2)
injectMotion(gx + 40, gy); frames(3)
injectButton(false, gx + 40, gy); frames(3)
check "splitter drag widens left pane", pa.width() > w0 + 30, $w0 & " -> " & $pa.width()
check "splitter keeps total", abs((pa.width() + pb.width()) - (w0 + wb0)) < 1.0

let st = findComponent[Stepper](root, "st")
let inc = findComponent[Button](st, "stepper-inc")
let dec = findComponent[Button](st, "stepper-deinc")
inc.click(); check "stepper inc", st.pos == 3.0, $st.pos
dec.click(); dec.click(); dec.click(); dec.click()
check "stepper clamps at min", st.pos == 0.0, $st.pos

let os = findComponent[OptionStepper](root, "os")
check "option stepper shows first", os.selectedIndex == 0
findComponent[Button](os, "inc").click()
check "option stepper inc -> 1", os.selectedIndex == 1, $os.selectedIndex
findComponent[Button](os, "deinc").click(); findComponent[Button](os, "deinc").click()
check "option stepper wraps -> 2", os.selectedIndex == 2, $os.selectedIndex

let co = findComponent[Collapsible](root, "co")
let hdr = findComponent[Component](co, "collapsible-header")
check "collapsible starts collapsed", co.collapsed
hdr.click()
check "collapsible click expands", not co.collapsed
hdr.click()
check "collapsible click collapses", co.collapsed

let nodeA = tv.findNode("root A")
check "tree finds node", nodeA != nil
let rend = findComponent[Component](nodeA, "")
var changed = false
tv.registerEvent(EventChange, proc(e: UIEvent) = changed = true)
let r1 = findComponent[Component](nodeA, "")  # first renderer
let (rx, ry) = findComponent[Component](findComponent[Component](nodeA, "treenode-container"), "text").center()
clickAt(rx, ry)
for c in nodeA.findComponentsUnderPoint(rx, ry): echo "  under: ", c.nodeName, " interactive=", (c of InteractiveComponent)
echo "  selected=", (if tv.selectedNode.isNil: "nil" else: "set"), " changed=", changed
check "tree click selects node", tv.selectedNode == nodeA and changed
let icon = findComponent[Component](nodeA, "treenode-expand-collapse-icon")
let wasExpanded = nodeA.expanded
let (ix, iy) = icon.center()
clickAt(ix, iy)
check "tree icon click toggles expand", nodeA.expanded != wasExpanded, $nodeA.expanded
app.screenImage.writeFile("/tmp/containers_live.png")
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
