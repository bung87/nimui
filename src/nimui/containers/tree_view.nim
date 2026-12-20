## Hierarchical tree (port of haxe.ui.containers.TreeView). Populate through code: addNode({text, icon, ...}).

import ../core/component
export component
import ../core/composite_builder
import ../core/item_renderer
import ../containers/box
import ../containers/scroll_view
import ../containers/tree_view_node
import ../events/ui_event
import ../events/tree_view_event
import ../util/variant
import std/strutils
export tree_view_node, tree_view_event

type
  TreeView* = ref object of TreeViewBase
  TreeViewBuilder* = ref object of ScrollViewBuilder

method addComponent*(self: TreeViewBuilder, child: Component): Component =
  if child of ItemRenderer: return child   # templates are routed by the XML builder
  procCall self.ScrollViewBuilder.addComponent(child)

proc newTreeView*(): TreeView =
  result = TreeView()
  result.setupScrollView(proc(c: Component): CompositeBuilder =
    TreeViewBuilder(component: c, contents: nil, contentsLayoutName: "vertical"),
    "TreeView", "ScrollView", "InteractiveComponent")

proc getNodes*(self: TreeView): seq[TreeViewNode] =
  for n in findComponents[TreeViewNode](self, "", 3):
    if n.parentNode.isNil: result.add n

proc addNode*(self: TreeView, data: Variant): TreeViewNode =
  result = newTreeViewNode(data)
  discard self.addComponent(result)

proc removeNode*(self: TreeView, node: TreeViewNode): TreeViewNode =
  discard self.removeComponent(node)
  node

proc clearNodes*(self: TreeView) =
  self.selectedNode = nil
  for n in self.getNodes(): discard self.removeComponent(n)

proc findNodes*(self: TreeView, fieldValue: string, fieldName: string = ""): seq[TreeViewNode] =
  for c in self.getNodes(): result.add c.findNodes(fieldValue, fieldName)

proc findNode*(self: TreeView, fieldValue: string, fieldName: string = ""): TreeViewNode =
  for c in self.getNodes():
    let n = c.findNode(fieldValue, fieldName)
    if not n.isNil: return n
  nil

proc findNodeByPath*(self: TreeView, path: string, field: string = ""): TreeViewNode =
  var parts = path.split('/')
  let part = parts[0]
  parts.delete(0)
  for node in self.getNodes():
    if node.matchesPathPart(part, field):
      if parts.len == 0: return node
      return node.findNodeByPath(parts.join("/"), field)
  nil
