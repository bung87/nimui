import std/strutils
import std/options
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/containers/[tree_view, tree_view_node]
import ../src/nimui/util/variant
import std/tables
proc obj(pairs: openArray[(string, Variant)]): Variant = Variant(kindVal: vkObject, objVal: pairs.toTable)
proc v(s: string): Variant = toVariant(s)
import ../src/nimui/runtime_component_builder
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/screen_impl
applyCurrentTheme()
let scr = screen.instance()
scr.width = 400; scr.height = 300
let root = fromString("""<vbox><treeview id="t" width="200" height="150" styleName="full-width">
<item-renderer layout="horizontal" width="100%"><label id="name" width="100%"/></item-renderer>
<item-renderer id="expandable" layout="horizontal" width="100%"><label id="text" width="100%"/><switch/></item-renderer>
</treeview></vbox>""")
discard scr.addComponent(root)
let tv = findComponent[TreeView](root, "t")
let a = tv.addNode(obj({"text": v("Group A")}))
a.expanded = true
discard a.addNode(obj({"name": v("CPU 1")}))
settle()
var failures = 0
proc check(name: string, ok: bool) =
  if ok: echo "PASS  ", name
  else:
    echo "FAIL  ", name
    inc failures
## two <item-renderer>s in a TreeView: the id="expandable" one is for nodes with children, the other for leaves
check "expandable renderer used for the group", not findComponent[Component](tv, "expandable").isNil
check "leaf renderer used for the child", not findComponent[Component](tv, "name").isNil
check "child label has height", findComponent[Component](tv, "name").height() > 0
check "group renderer is not the leaf one", findComponent[Component](tv, "text") != nil
echo "failures: ", failures
