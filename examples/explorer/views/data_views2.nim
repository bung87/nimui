## Ports of TreeViewLazyLoadingView, DynamicTablesView, FormsView, PropertyGridsView.
import std/[random, strutils, options, tables]
import ../../../src/nimui/containers/tree_view
import ../../../src/nimui/containers/tree_view_node
import ../../../src/nimui/containers/table_view
import ../../../src/nimui/containers/form
import ../../../src/nimui/containers/properties/property_grid
import ../../../src/nimui/containers/properties/property_editor
import ../../../src/nimui/containers/box
import ../../../src/nimui/components/column
import ../../../src/nimui/components/text_field
import ../../../src/nimui/events/tree_view_event
import ../../../src/nimui/events/validator_event
import ../../../src/nimui/notifications/notification_manager
import ../../../src/nimui/notifications/notification_data
import ../../../src/nimui/notifications/notification_type
import ../../../src/nimui/data/array_data_source
import ../../../src/nimui/runtime_component_builder
import ../view_registry
import ./util

# ------------------------------------------------------------------------------- TreeViewLazyLoadingView
proc hasChildNodes(c: Component): bool =
  ## Haxe: node.findComponents(TreeViewNode).length != 0
  for ch in c.childComponents:
    if ch of TreeViewNode or hasChildNodes(ch): return true

proc treeLazy(root: Component) =
  let tv1 = TreeView(find(root, "tv1"))
  let r = tv1.addNode(obj({"text": v("root"), "icon": v("icons/svg/shapes.svg")}))
  r.expandable = true
  tv1.registerEvent(EventNodeExpanded, proc(e: TreeViewEvent) =
    let node = TreeViewNode(e.node)
    if hasChildNodes(node): return          # already populated (the example assumes children mean that)
    for _ in 0 ..< rand(2) + 1:
      let child = node.addNode(obj({"text": v("expandable node - " & $rand(0xFE)), "icon": v("icons/svg/shapes.svg")}))
      child.expandable = true
    for _ in 0 ..< rand(2) + 1:
      discard node.addNode(obj({"text": v("node - " & $rand(0xFE)), "icon": v("icons/svg/tooltips.svg")})))
  tv1.registerEvent(EventNodeCollapsed, proc(e: TreeViewEvent) = TreeViewNode(e.node).clearNodes())

# ------------------------------------------------------------------------------------ DynamicTablesView
proc fillDynamicTable(tv: TableView) =
  let columnCount = rand(4) + 5
  var ids: seq[string]
  for _ in 0 ..< columnCount:
    let id = "col" & $rand(0xFE)
    ids.add id
    let c = tv.addColumn(id)
    c.id = id
    c.width = 100.0
  let ds = newArrayDataSource[Variant]()
  for i in 0 ..< 10:
    var pairs: seq[(string, Variant)]
    for id in ids: pairs.add (id, v(id & "-" & $i))
    discard ds.add(obj(pairs))
  tv.dataSource = ds

proc dynamicTables(root: Component) =
  let container = find(root, "tableContainer")
  root.onClick("createDynamicTableButton", proc(e: MouseEvent) =
    let tv = newTableView()
    tv.width = 300.0
    tv.height = 200.0
    fillDynamicTable(tv)
    discard container.addComponent(tv))
  root.onClick("reuseDynamicTableButton", proc(e: MouseEvent) =
    for ch in container.childComponents:
      if ch of TableView:
        TableView(ch).clearContents(true)
        fillDynamicTable(TableView(ch)))

# ------------------------------------------------------------------------------------------- FormsView
proc forms(root: Component) =
  let form4 = Form(find(root, "form4"))
  proc showErr(field, label: string) =
    let f = InteractiveComponent(find(root, field))
    if form4.invalidFieldMessages.hasKey(f):
      let l = find(root, label)
      l.behaviours.set("text", v(form4.invalidFieldMessages[f].join("\n")))
      l.show()
  form4.registerEvent(EventInvalidData, proc(e: ValidatorEvent) =
    showErr("username4", "username4error"); showErr("password4", "password4error"); showErr("system4", "system4error"))
  form4.registerEvent(EventSubmitStart, proc(e: UIEvent) =
    for id in ["username4error", "password4error", "system4error"]: find(root, id).hide())
  form4.registerEvent(EventSubmit, proc(e: UIEvent) =
    discard notification_manager.instance().addNotification(NotificationData(
      title: "Form Submitted", body: "Login form submitted successfully!", `type`: NotificationType.Success)))

# ------------------------------------------------------------------------------------ PropertyGridsView
type RotationEditor = ref object of PropertyEditor
  fieldX, fieldY, fieldZ: Component

method applyValue*(self: RotationEditor, value: Variant) =
  let parts = value.toString().split(';')
  for i, f in [self.fieldX, self.fieldY, self.fieldZ]:
    if i < parts.len: f.behaviours.set("text", v(parts[i]))

proc newRotationEditor(): PropertyEditor =
  let e = RotationEditor()
  e.layoutFactory = proc(): Layout = newHorizontalLayout()
  e.initComponent("PropertyEditor", "HBox", "Box")
  e.addTypeClasses("PropertyEditor", "HBox", "Box")
  let content = fromString("""<hbox width="100%" style="padding-left: 5px;padding-right: 5px;spacing:0">
    <label text="X:" verticalAlign="center" style="font-weight: bold" />
    <textfield id="fieldX" width="100%" styleName="no-border" style="text-align:center;padding: 6px 0px;" />
    <label text="Y:" verticalAlign="center" style="font-weight: bold" />
    <textfield id="fieldY" width="100%" styleName="no-border" style="text-align:center;padding: 6px 0px;" />
    <label text="Z:" verticalAlign="center" style="font-weight: bold" />
    <textfield id="fieldZ" width="100%" styleName="no-border" style="text-align:center;padding: 6px 0px;" />
  </hbox>""")
  e.fieldX = find(content, "fieldX"); e.fieldY = find(content, "fieldY"); e.fieldZ = find(content, "fieldZ")
  discard e.addComponent(content)
  PropertyEditor(e)

proc propertyGrids(root: Component) =
  registerEditor("rotation-xyz", newRotationEditor)

proc registerDataViews2*() =
  registerView("TreeViewLazyLoadingView", treeLazy)
  registerView("DynamicTablesView", dynamicTables)
  registerView("FormsView", forms)
  registerView("PropertyGridsView", propertyGrids)
