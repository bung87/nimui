## Ports of ListViewsView, TableViewsView, DropDownsView, TreeViewsView.
import std/[random, strutils, options, tables]
import ../../../src/nimui/containers/list_view
import ../../../src/nimui/containers/table_view
import ../../../src/nimui/containers/tree_view
import ../../../src/nimui/containers/tree_view_node
import ../../../src/nimui/components/drop_down
import ../../../src/nimui/components/check_box
import ../../../src/nimui/components/option_box
import ../../../src/nimui/containers/box
import ../../../src/nimui/data/data_source
import ../../../src/nimui/util/timer
import ../runtime_hooks
import ../view_registry
import ./util

const tiny = "haxeui-core/styles/default/haxeui_tiny.png"

# ---------------------------------------------------------------------------------------- ListViewsView
proc listViews(root: Component) =
  proc addItems(id: string, n: int, mk: proc(ds: DataSource[Variant]): Variant {.closure.}) =
    let ds = find(root, id).dataSource
    ds.allowCallbacks = false                 # speeds things up a little
    for i in 0 ..< n: discard ds.add(mk(ds))
    ds.allowCallbacks = true
    ds.notifyChange()
  root.onClick("addItems1", proc(e: MouseEvent) =
    addItems("lv1", 100, proc(ds: DataSource[Variant]): Variant = obj({"text": v("Item " & $(ds.size + 1))})))
  root.onClick("addItems2", proc(e: MouseEvent) =
    addItems("lv2", 100, proc(ds: DataSource[Variant]): Variant =
      obj({"item": v("Item " & $(ds.size + 1)), "complete": v(true), "image": v(tiny)})))
  root.onClick("addVirtualItems1", proc(e: MouseEvent) =
    addItems("virtualList1", 100000, proc(ds: DataSource[Variant]): Variant =
      obj({"item": v("Item " & $(ds.size + 1)), "complete": v(true), "image": v(tiny)})))

# --------------------------------------------------------------------------------------- TableViewsView
const statusIcons = ["icons/Status_Available.png", "icons/Status_None.png", "icons/Status_Partially.png", "icons/Status_Unavailable.png"]

proc randomTableItem(): Variant =
  obj({"colA": v(rand(1) == 0), "colX": v(statusIcons[rand(3)]), "colB": v(rand(99)), "colC": v("Status " & $rand(999))})

var gTableTimer: Timer = nil

proc tableViews(root: Component) =
  let tv4 = find(root, "tv4")
  for i in 0 ..< 6: discard tv4.dataSource.add(randomTableItem())
  let tv1 = find(root, "tv1")
  gTableTimer = newTimer(100, proc() =
    if root.isDisposed: return
    let n = tv1.dataSource.size
    if n > 0:
      let idx = rand(n - 1)
      if idx < tv4.dataSource.size: discard tv4.dataSource.updateItem(idx, randomTableItem()))
  let filter = find(root, "tv6Filter")
  let tv6 = find(root, "tv6")
  root.onChange("tv6Filter", proc(e: UIEvent) =
    let text = filter.text
    if text.len == 0: tv6.dataSource.clearFilter()
    else:
      let needle = text.toLowerAscii()
      tv6.dataSource.applyFilter(proc(index: int, d: Variant): bool =
        d.getField("name").toString().toLowerAscii().contains(needle)))

proc tableViewsHidden(root: Component) =
  if not gTableTimer.isNil:
    gTableTimer.stop()
    gTableTimer = nil

# --------------------------------------------------------------------------------------- DropDownsView
type MyDropDownHandler = ref object of IDropDownHandler
  dd: DropDown
  view: Component

method component*(self: MyDropDownHandler): Component =
  if self.view.isNil:
    self.view = fromXmlResource("views/mydropdownhandler.xml")
    let h = self
    self.view.onClick("applyButton", proc(e: MouseEvent) =
      var items: seq[string]
      for id in ["checkbox1", "checkbox2", "checkbox3", "optionbox1", "optionbox2", "optionbox3"]:
        if CheckBox(find(h.view, id)).selected: items.add id
      h.dd.text = (if items.len == 0: "Select Item(s)" else: items.join(", "))
      h.dd.hideDropDown()
      h.dd.dispatch(newUIEvent(EventChange)))
  self.view

proc dropDowns(root: Component) =
  dropDownHandlerMap["myDropDownHandler"] = proc(dd: DropDown): IDropDownHandler = IDropDownHandler(MyDropDownHandler(dd: dd))

# --------------------------------------------------------------------------------------- TreeViewsView
proc treeViews(root: Component) =
  proc plain(parent: auto, text: string, expanded = false): TreeViewNode =
    result = parent.addNode(obj({"text": v(text), "icon": v(tiny)}))
    if expanded: result.behaviours.set("expanded", toVariant(true))
  proc rich(parent: auto, text: string, count = -1, withProgress = true): TreeViewNode =
    var pairs = @[("text", v(text)), ("icon", v(tiny)), ("progress", v(rand(99))), ("checked", v(rand(1) == 0))]
    if count >= 0: pairs.add ("count", v(count))
    result = parent.addNode(obj(pairs))

  let tv1 = TreeView(find(root, "tv1"))
  let a = plain(tv1, "root A", true)
  let a1 = plain(a, "child A-1")
  for i in 1 .. 3: discard plain(a1, "child A-1-" & $i)
  let a2 = plain(a, "child A-2")
  for i in 1 .. 2: discard plain(a2, "child A-2-" & $i)
  let a3 = plain(a, "child A-3")
  for i in 1 .. 4: discard plain(a3, "child A-3-" & $i)
  discard plain(a, "child A-4"); discard plain(a, "child A-5")

  let tv2 = TreeView(find(root, "tv2"))
  let r = tv2.addNode(obj({"text": v("root A"), "icon": v(tiny), "count": v(5)}))
  r.behaviours.set("expanded", toVariant(true))
  for (name, kids, count) in [("child A-1", 3, 3), ("child A-2", 2, 2), ("child A-3", 4, 4), ("child A-4", 0, 3), ("child A-5", 0, 3)]:
    let c = rich(r, name, count)
    if kids > 0:
      c.behaviours.set("expanded", toVariant(true))
      for i in 1 .. kids: discard rich(c, name & "-" & $i)

proc registerDataViews*() =
  registerView("ListViewsView", listViews)
  registerView("TableViewsView", tableViews, hidden = tableViewsHidden)
  registerView("DropDownsView", dropDowns)
  registerView("TreeViewsView", treeViews)
