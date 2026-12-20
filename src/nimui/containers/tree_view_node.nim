## Tree view node and the TreeViewBase host type (port of haxe.ui.containers.TreeViewNode).

import std/[strutils, options, algorithm]
import ../core/component
export component
import ../core/composite_builder
import ../core/item_renderer
import ../core/basic_item_renderer
import ../core/interactive_component
import ../containers/box
import ../containers/vbox
import ../containers/hbox
import ../layouts/vertical_layout
import ../layouts/layout as layoutMod
import ../containers/scroll_view
import ../components/image
import ../events/ui_event
import ../events/mouse_event
import ../events/tree_view_event
import ../util/variant
import ../behaviours/behaviour
import ../behaviours/data_behaviour
export scroll_view, data_behaviour

type
  TreeViewBase* = ref object of ScrollView
    selectedNodeVal*: Component
    itemRendererFn*: proc(): ItemRenderer {.closure.}
    expandableRendererFn*: proc(): ItemRenderer {.closure.}

  TreeViewNode* = ref object of VBox
    parentNode*: TreeViewNode
    dataVal*: Variant
    expandableVal*: bool
    isExpandableForced*: bool

  TreeViewNodeBuilder* = ref object of CompositeBuilder
    nodeContainer*: HBox
    expandCollapseIcon*: Image
    renderer*: ItemRenderer
    childContainer*: VBox
    isExpandable*: bool

  TreeViewNodeExpandedBehaviour* = ref object of DataBehaviour
  TreeViewNodeExpandableBehaviour* = ref object of DataBehaviour

proc newTreeViewNode*(data: Variant = newVariant()): TreeViewNode

proc treeViewOf*(c: Component): TreeViewBase =
  var p = c.parentComponent
  while not p.isNil:
    if p of TreeViewBase: return TreeViewBase(p)
    p = p.parentComponent
  nil

proc newTreeRenderer(tv: TreeViewBase, expandable: bool): ItemRenderer =
  if expandable and not tv.expandableRendererFn.isNil: return tv.expandableRendererFn()
  if not tv.itemRendererFn.isNil: return tv.itemRendererFn()
  newBasicItemRenderer()

proc expanded*(self: TreeViewNode): bool = self.behaviours.get("expanded").toBool()
proc `expanded=`*(self: TreeViewNode, val: bool) = self.behaviours.set("expanded", toVariant(val))
proc data*(self: TreeViewNode): Variant = self.dataVal
proc `data=`*(self: TreeViewNode, value: Variant) =
  self.dataVal = value
  self.invalidateComponentData()

proc selectedNode*(self: TreeViewBase): TreeViewNode =
  if self.selectedNodeVal.isNil: nil else: TreeViewNode(self.selectedNodeVal)

proc `selectedNode=`*(self: TreeViewBase, node: TreeViewNode) =
  let prev = self.selectedNode
  if prev == node: return
  if not prev.isNil:
    let r = findComponent[ItemRenderer](prev, "")
    if not r.isNil: r.removeClass(":node-selected", true, true)
  self.selectedNodeVal = node
  if not node.isNil:
    var p = node.parentNode
    while not p.isNil:
      p.expanded = true
      p = p.parentNode
    let r = findComponent[ItemRenderer](node, "")
    if not r.isNil:
      r.addClass(":node-selected", true, true)
      self.ensureVisible(r)
  self.dispatch(newUIEvent(EventChange))

proc updateIconClass*(self: TreeViewNodeBuilder) =
  if self.expandCollapseIcon.isNil: return
  let node = TreeViewNode(self.component)
  if node.expanded: self.expandCollapseIcon.swapClass("node-expanded", "node-collapsed")
  else: self.expandCollapseIcon.swapClass("node-collapsed", "node-expanded")

proc builderOf(node: TreeViewNode): TreeViewNodeBuilder = TreeViewNodeBuilder(node.compositeBuilder)

method validateData*(self: TreeViewNodeExpandedBehaviour) =
  let node = TreeViewNode(self.component)
  let cc = findComponent[Component](node, "treenode-child-container")
  let b = builderOf(node)
  if not cc.isNil:
    if self.value.toBool(): cc.show() else: cc.hide()
    b.updateIconClass()
  let tv = treeViewOf(node)
  if not tv.isNil:
    tv.dispatch(newTreeViewEvent(if self.value.toBool(): EventNodeExpanded else: EventNodeCollapsed, node))

proc makeExpandableRendererChanges(self: TreeViewNodeBuilder) =
  let node = TreeViewNode(self.component)
  let tv = treeViewOf(node)
  self.updateIconClass()
  if not self.renderer.isNil and not tv.isNil:
    let wasSelected = tv.selectedNodeVal == Component(node)
    let idx = self.renderer.itemIndex
    let data = self.renderer.data
    let nr = newTreeRenderer(tv, true)
    nr.data = data
    nr.itemIndex = idx
    discard self.nodeContainer.removeComponent(self.renderer)
    self.renderer = nr
    discard self.nodeContainer.addComponent(nr)
    if wasSelected: tv.selectedNodeVal = node

proc makeNonExpandableRendererChanges(self: TreeViewNodeBuilder) =
  let node = TreeViewNode(self.component)
  let tv = treeViewOf(node)
  if not self.expandCollapseIcon.isNil:
    self.expandCollapseIcon.removeClasses(["node-collapsed", "node-expanded"])
  if not self.renderer.isNil and not tv.isNil:
    let data = self.renderer.data
    let nr = newTreeRenderer(tv, false)
    nr.data = data
    discard self.nodeContainer.removeComponent(self.renderer)
    self.renderer = nr
    discard self.nodeContainer.addComponent(nr)

proc changeToExpandableRenderer(self: TreeViewNodeBuilder) =
  if self.isExpandable: return
  self.isExpandable = true
  if not self.nodeContainer.isNil: self.makeExpandableRendererChanges()

proc changeToNonExpandableRenderer(self: TreeViewNodeBuilder) =
  if not self.isExpandable: return
  self.isExpandable = false
  if not self.nodeContainer.isNil: self.makeNonExpandableRendererChanges()

method validateData*(self: TreeViewNodeExpandableBehaviour) =
  let b = builderOf(TreeViewNode(self.component))
  if self.value.toBool(): b.changeToExpandableRenderer() else: b.changeToNonExpandableRenderer()

proc onExpandCollapseClicked(self: TreeViewNodeBuilder, e: MouseEvent) =
  if not self.isExpandable: return
  e.canceled = true
  let node = TreeViewNode(self.component)
  node.expanded = not node.expanded
  self.updateIconClass()

proc interactivesUnder(node: TreeViewNode, x, y: float): int =
  for c in node.findComponentsUnderPoint(x, y):
    if c of InteractiveComponent and c != Component(node): inc result

method onInitialize*(self: TreeViewNodeBuilder) =
  let node = TreeViewNode(self.component)
  let tv = treeViewOf(node)
  let selfRef = self
  self.nodeContainer = newHBox()
  self.nodeContainer.addClass("treenode-container")
  self.expandCollapseIcon = newImage()
  self.expandCollapseIcon.addClass("treenode-expand-collapse-icon")
  self.expandCollapseIcon.id = "treenode-expand-collapse-icon"
  self.expandCollapseIcon.registerEvent(EventClick, proc(e: MouseEvent) = selfRef.onExpandCollapseClicked(e))
  self.nodeContainer.registerEvent(EventClick, proc(e: MouseEvent) =
    if selfRef.expandCollapseIcon.hitTest(e.screenX, e.screenY): return
    if interactivesUnder(node, e.screenX, e.screenY) > 0: return
    let tv = treeViewOf(node)
    if not tv.isNil: tv.selectedNode = node)
  self.nodeContainer.registerEvent(EventDblClick, proc(e: MouseEvent) =
    if interactivesUnder(node, e.screenX, e.screenY) > 0: return
    selfRef.onExpandCollapseClicked(e))
  discard self.nodeContainer.addComponent(self.expandCollapseIcon)
  self.renderer = newTreeRenderer(tv, false)
  if not node.parentComponent.isNil:
    self.renderer.itemIndex = node.parentComponent.getComponentIndex(node)
  self.renderer.data = node.dataVal
  discard self.nodeContainer.addComponent(self.renderer)
  if self.isExpandable: self.makeExpandableRendererChanges()
  discard node.addComponentAt(self.nodeContainer, 0)

method validateComponentData*(self: TreeViewNodeBuilder) =
  if not self.renderer.isNil: self.renderer.data = TreeViewNode(self.component).dataVal

proc ensureChildContainer(self: TreeViewNodeBuilder) =
  if not self.childContainer.isNil: return
  let node = TreeViewNode(self.component)
  self.childContainer = newVBox()
  if node.expanded: self.childContainer.show() else: self.childContainer.hide()
  self.childContainer.addClass("treenode-child-container")
  self.childContainer.id = "treenode-child-container"
  discard node.addComponent(self.childContainer)

method addComponent*(self: TreeViewNodeBuilder, child: Component): Component =
  if child == Component(self.renderer) or child == Component(self.childContainer): return nil
  if child of TreeViewNode:
    TreeViewNode(child).parentNode = TreeViewNode(self.component)
    self.ensureChildContainer()
    self.changeToExpandableRenderer()
    return self.childContainer.addComponent(child)
  nil

method addComponentAt*(self: TreeViewNodeBuilder, child: Component, index: int): Component =
  if child == Component(self.renderer) or child == Component(self.childContainer): return nil
  if child of TreeViewNode:
    TreeViewNode(child).parentNode = TreeViewNode(self.component)
    self.ensureChildContainer()
    self.changeToExpandableRenderer()
    return self.childContainer.addComponentAt(child, index)
  nil

method removeComponent*(self: TreeViewNodeBuilder, child: Component, dispose: bool = true, invalidate: bool = true): Component =
  if child of TreeViewNode:
    TreeViewNode(child).parentNode = nil
    result = self.childContainer.removeComponent(child, dispose, invalidate)
    if self.childContainer.numComponents == 0 and not TreeViewNode(self.component).expandableVal:
      self.changeToNonExpandableRenderer()

proc newTreeViewNode*(data: Variant = newVariant()): TreeViewNode =
  result = TreeViewNode(dataVal: data)
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder = TreeViewNodeBuilder(component: c)
  result.layoutFactory = proc(): Layout = newVerticalLayout()
  result.initComponent("TreeViewNode", "VBox", "Box")
  result.addTypeClasses("TreeViewNode", "VBox", "Box")
  Box(result).registerBoxBehaviours()
  result.behaviours.register("expanded", proc(c: ComponentRoot): Behaviour =
    let b = TreeViewNodeExpandedBehaviour(); b.initBehaviour(c); b, toVariant(false))
  result.behaviours.register("expandable", proc(c: ComponentRoot): Behaviour =
    let b = TreeViewNodeExpandableBehaviour(); b.initBehaviour(c); b)
  result.behaviours.applyDefaults()

proc expandable*(self: TreeViewNode): bool = self.expandableVal
proc `expandable=`*(self: TreeViewNode, v: bool) =
  self.expandableVal = v
  self.behaviours.set("expandable", toVariant(v))

proc getNodes*(self: TreeViewNode): seq[TreeViewNode] =
  for n in findComponents[TreeViewNode](self, "", 3):
    if n != self and n.parentNode == self: result.add n

proc addNode*(self: TreeViewNode, data: Variant): TreeViewNode =
  result = newTreeViewNode(data)
  discard self.addComponent(result)

proc removeNode*(self: TreeViewNode, node: TreeViewNode): TreeViewNode =
  discard self.removeComponent(node)
  node

proc clearNodes*(self: TreeViewNode) =
  for n in self.getNodes(): discard self.removeComponent(n)

proc text*(self: TreeViewNode): string = self.dataVal.getField("text").toString()
proc `text=`*(self: TreeViewNode, v: string) =
  var d = self.dataVal
  d.setField("text", toVariant(v))
  self.data = d
proc icon*(self: TreeViewNode): Variant = self.dataVal.getField("icon")
proc `icon=`*(self: TreeViewNode, v: Variant) =
  var d = self.dataVal
  d.setField("icon", v)
  self.data = d

proc nodeFieldName(self: TreeViewNode, field: string): string =
  if field.len > 0: return field
  if self.dataVal.hasField("id"): "id"
  elif self.dataVal.hasField("nodeId"): "nodeId"
  else: "text"

proc nodePath*(self: TreeViewNode, field: string = ""): string =
  let f = self.nodeFieldName(field)
  var parts: seq[string]
  var p = self
  while not p.isNil:
    parts.add p.dataVal.getField(f).toString()
    p = p.parentNode
  parts.reverse()
  parts.join("/")

proc selected*(self: TreeViewNode): bool =
  let tv = treeViewOf(self)
  not tv.isNil and tv.selectedNodeVal == Component(self)

proc findNodes*(self: TreeViewNode, fieldValue: string, fieldName: string = ""): seq[TreeViewNode] =
  let f = if fieldName.len == 0: "text" else: fieldName
  if self.dataVal.hasField(f) and self.dataVal.getField(f).toString() == fieldValue: result.add self
  for c in self.getNodes(): result.add c.findNodes(fieldValue, f)

proc findNode*(self: TreeViewNode, fieldValue: string, fieldName: string = ""): TreeViewNode =
  let r = self.findNodes(fieldValue, fieldName)
  if r.len > 0: r[0] else: nil

proc matchesPathPart*(self: TreeViewNode, part: string, field: string): bool =
  let f = self.nodeFieldName(field)
  self.dataVal.hasField(f) and self.dataVal.getField(f).toString() == part

proc findNodeByPath*(self: TreeViewNode, path: string, field: string = ""): TreeViewNode =
  var parts = path.split('/')
  let part = parts[0]
  parts.delete(0)
  for node in self.getNodes():
    if node.matchesPathPart(part, field):
      if parts.len == 0: return node
      return node.findNodeByPath(parts.join("/"), field)
  nil
