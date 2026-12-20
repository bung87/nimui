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
import ../src/nimui/containers/tree_view_node
import ../src/nimui/events/tree_view_event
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

proc obj(text: string): Variant =
  result = newObjectVariant()
  result.setField("text", toVariant(text))
let app = newAppImpl()
app.options.width = 300; app.options.height = 420
var root: Component
var tv: TreeView
app.init(proc() =
  root = fromString("<vbox style=\"padding:10px\"/>")
  tv = newTreeView()
  tv.width = 220; tv.height = 330
  let a = tv.addNode(obj("root A"))
  let a1 = a.addNode(obj("child A-1"))
  discard a1.addNode(obj("leaf A-1-1"))
  discard a1.addNode(obj("leaf A-1-2"))
  discard a.addNode(obj("child A-2"))
  let b = tv.addNode(obj("root B"))
  discard b.addNode(obj("child B-1"))
  discard tv.addNode(obj("root C"))
  discard root.addComponent(tv)
  discard screen.instance().addComponent(root))
proc frames(n: int) =
  for _ in 0 ..< n: app.frame(); delay(25)
var failures = 0
proc check(name: string, ok: bool, info = "") =
  echo (if ok: "PASS  " else: "FAIL  "), name, (if info.len > 0: "  (" & info & ")" else: "")
  if not ok: inc failures
proc ctr(c: Component): (float, float) =
  let (x, y) = c.screenXY()
  (x + c.width() / 2, y + c.height() / 2)
proc clickC(c: Component) =
  let (x, y) = c.ctr()
  injectMotion(x, y); frames(2)
  injectButton(true, x, y); frames(2)
  injectButton(false, x, y); frames(30)
proc textOf(n: TreeViewNode): Component = findComponent[Component](findComponent[Component](n, "treenode-container"), "text")
proc iconOf(n: TreeViewNode): Component = findComponent[Component](n, "treenode-expand-collapse-icon")
proc hasSel(c: Component): bool =
  if c.hasClass(":node-selected"): return true
  for ch in c.childComponents:
    if hasSel(ch): return true
frames(20)

let rootA = tv.findNode("root A")
let rootB = tv.findNode("root B")
let rootC = tv.findNode("root C")
check "3 top-level nodes", tv.getNodes().len == 3, $tv.getNodes().len
check "findNode by text", not rootA.isNil and not rootB.isNil and not rootC.isNil
check "findNodeByPath", tv.findNodeByPath("root A/child A-1/leaf A-1-2") != nil
check "nodes start collapsed", not rootA.expanded and not rootB.expanded
let a1 = rootA.findNode("child A-1")
check "children hidden (child container) while parent collapsed", a1.parentComponent.hidden and a1.parentComponent.id == "treenode-child-container"
check "nodePath", a1.nodePath() == "root A/child A-1", a1.nodePath()
check "expandable icon on nodes with children", not iconOf(rootA).hidden
check "no expand icon on a leaf", iconOf(rootC).hidden or not rootC.expandable

# --- expand / collapse by icon, with events
var expanded, collapsed = 0
var lastNode: Component
tv.registerEvent(EventNodeExpanded, proc(e: TreeViewEvent) = inc expanded; lastNode = e.node)
tv.registerEvent(EventNodeCollapsed, proc(e: TreeViewEvent) = inc collapsed; lastNode = e.node)
let h0 = findComponent[Component](tv, "scrollview-contents").height()
clickC(iconOf(rootA))
check "icon click expands", rootA.expanded
check "NodeExpanded event with the node", expanded == 1 and lastNode == Component(rootA), $expanded
check "children now visible", not a1.hidden
let h1 = findComponent[Component](tv, "scrollview-contents").height()
check "tree content grows on expand", h1 > h0, $h0 & " -> " & $h1
clickC(iconOf(rootA))
check "icon click collapses", not rootA.expanded
check "NodeCollapsed event", collapsed == 1, $collapsed
check "tree content shrinks back", abs(findComponent[Component](tv, "scrollview-contents").height() - h0) < 1.0, $findComponent[Component](tv, "scrollview-contents").height()
rootA.expanded = true; frames(6)
check "programmatic expand", rootA.expanded and not a1.hidden
check "programmatic expand fires event", expanded == 2, $expanded

# --- nested expand
a1.expanded = true; frames(6)
check "nested expand shows leaves", not rootA.findNode("leaf A-1-1").hidden

# --- selection
var changes = 0
tv.registerEvent(EventChange, proc(e: UIEvent) = inc changes)
clickC(textOf(rootB))
check "click selects node", tv.selectedNode == rootB, (if tv.selectedNode.isNil: "nil" else: "other")
check "item renderer gets :node-selected", hasSel(Component(findComponent[Component](rootB, "treenode-container")))
check "Change fired once", changes == 1, $changes
clickC(textOf(rootC))
check "selecting another moves the selection", tv.selectedNode == rootC
check "previous node renderer loses :node-selected", not hasSel(Component(findComponent[Component](rootB, "treenode-container")))
check "new selection renderer has it", hasSel(Component(findComponent[Component](rootC, "treenode-container")))
tv.selectedNode = rootA; frames(4)
check "programmatic selectedNode", tv.selectedNode == rootA
check "node.selected reflects selection", rootA.selected and not rootC.selected

# --- remove / clear
let beforeN = tv.getNodes().len
discard tv.removeNode(rootC); frames(6)
check "removeNode", tv.getNodes().len == beforeN - 1 and tv.findNode("root C").isNil
discard rootA.removeNode(rootA.findNode("child A-2")); frames(4)
check "child removeNode", rootA.findNode("child A-2").isNil and rootA.getNodes().len == 1
tv.clearNodes(); frames(6)
check "clearNodes", tv.getNodes().len == 0
check "selectedNode cleared", tv.selectedNode.isNil

# --- many nodes -> scrollbar, scroll via wheel
for i in 1 .. 30: discard tv.addNode(obj("item " & $i))
frames(10)
let vs = findComponent[Component](tv, "scrollview-vscroll")
check "scrollbar appears for many nodes", not vs.isNil
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
