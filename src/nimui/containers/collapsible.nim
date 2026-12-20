## Expandable disclosure container with clickable toggle icon and animated body expansion.

import ../core/component
export component
import ../core/composite_builder
import ../containers/box
import ../containers/hbox
import ../containers/vbox
import ../containers/header
import ../components/label
import ../components/image
import ../layouts/vertical_layout
import ../layouts/layout as layoutMod
import ../events/ui_event
import ../events/mouse_event
import ../behaviours/behaviour
import ../behaviours/data_behaviour
import ../util/variant
export data_behaviour

type
  Collapsible* = ref object of Box
    collapsedVal*: bool

  CollapsibleBuilder* = ref object of CompositeBuilder
    header*: HBox
    content*: VBox

type
  CollapsibleCollapsedBehaviour* = ref object of DataBehaviour

# --- forward declarations (auto) ---
method validateData*(self: CollapsibleCollapsedBehaviour)
method create*(self: CollapsibleBuilder)
method addComponent*(self: CollapsibleBuilder, child: Component): Component
type
  CollapsibleTextBehaviour* = ref object of DataBehaviour
  CollapsibleLayout* = ref object of VerticalLayout

method validateData*(self: CollapsibleTextBehaviour) =
  let label = findComponent[Label](self.component, "collapsible-label")
  if not label.isNil: label.text = self.value.toString()

proc collapsibleDepth*(c: Component): int =
  var parent = c.parentComponent
  while not parent.isNil:
    if parent.hasClass("collapsible-content") and not parent.parentComponent.isNil and parent.parentComponent of Collapsible:
      inc result
    parent = parent.parentComponent

method applyIndent*(self: CollapsibleLayout, content: Component, depth: int) {.base.} =
  if depth == 0 or content.isNil: return
  for c in content.childComponents:
    if c of Collapsible: continue
    c.marginLeft = float(depth + 1) * 16.0

method repositionChildren*(self: CollapsibleLayout) =
  procCall self.VerticalLayout.repositionChildren()
  let depth = collapsibleDepth(self.component)
  let header = findComponent[Component](self.component, "collapsible-header")
  let offset = if depth == 0: 5.0 else: 0.0
  if not header.isNil: header.paddingLeft = offset + float(depth) * 16.0
  let content = findComponent[Component](self.component, "collapsible-content", false)
  self.applyIndent(content, depth)

proc newCollapsible*(titleText: string = "", collapsed: bool = true): Collapsible

proc collapsed*(self: Collapsible): bool {.inline.}
proc `collapsed=`*(self: Collapsible, val: bool) {.inline.}
method validateData*(self: CollapsibleCollapsedBehaviour) =
  let col = Collapsible(self.component)
  let builder = CollapsibleBuilder(col.compositeBuilder)
  col.collapsedVal = self.value.toBool()

  let icon = findComponent[Component](col, "collapsible-icon")
  let label = findComponent[Component](col, "collapsible-label")
  if col.collapsedVal:
    builder.header.swapClass("collapsed", "expanded")
    if not icon.isNil: icon.swapClass("collapsed", "expanded")
    if not label.isNil: label.swapClass("collapsed", "expanded")
    builder.content.hide()
  else:
    builder.header.swapClass("expanded", "collapsed")
    if not icon.isNil: icon.swapClass("expanded", "collapsed")
    if not label.isNil: label.swapClass("expanded", "collapsed")
    builder.content.show()
  col.invalidateComponentLayout()
  col.dispatch(newUIEvent(EventChange))

proc newCollapsibleBuilder*(col: Collapsible): CollapsibleBuilder =
  CollapsibleBuilder(component: col, header: nil, content: nil)

method create*(self: CollapsibleBuilder) =
  let col = Collapsible(self.component)

  self.header = newHBox()
  self.header.percentWidth = 100.0
  self.header.id = "collapsible-header"
  self.header.addClass("collapsible-header")

  let icon = newImage()
  icon.id = "collapsible-icon"
  icon.addClass("collapsible-icon")
  discard self.header.addComponent(icon)

  let lbl = newLabel("Collapsible")
  lbl.id = "collapsible-label"
  lbl.addClass("collapsible-label")
  discard self.header.addComponent(lbl)

  discard self.component.addComponent(self.header)

  self.content = newVBox()
  self.content.id = "collapsible-content"
  self.content.addClass("collapsible-content")
  self.content.hide()
  discard self.component.addComponent(self.content)

  self.header.registerEvent(EventClick, proc(e: MouseEvent) =
    col.collapsed = not col.collapsed
  )

method addComponent*(self: CollapsibleBuilder, child: Component): Component =
  if child of Header:
    child.horizontalAlign = "right"
    return self.header.addComponent(child)
  if child == self.header or child == self.content: return nil
  if not self.content.isNil:
    return self.content.addComponent(child)
  procCall self.CompositeBuilder.addComponent(child)

proc setupCollapsible*(result: Collapsible, collapsed: bool, titleText: string, typeNames: varargs[string]) =
  ## Haxe Collapsible constructor body (sub-classes set layoutFactory / compositeBuilderFactory first)
  if result.layoutFactory.isNil: result.layoutFactory = proc(): Layout =
      let l = CollapsibleLayout(); l.calcFullHeights = true; l
  if result.compositeBuilderFactory.isNil:
    result.compositeBuilderFactory = proc(c: Component): CompositeBuilder = newCollapsibleBuilder(Collapsible(c))
  if typeNames.len > 0: result.initComponent(typeNames)
  else: result.initComponent("Collapsible", "Box")
  if typeNames.len > 0: result.addTypeClasses(typeNames)
  else: result.addTypeClasses("Collapsible", "Box")
  Box(result).registerBoxBehaviours()

  result.behaviours.register("collapsed", proc(c: ComponentRoot): Behaviour =
    let b = CollapsibleCollapsedBehaviour(); b.initBehaviour(c); b
  , toVariant(collapsed))

  result.behaviours.register("text", proc(c: ComponentRoot): Behaviour =
    let b = CollapsibleTextBehaviour(); b.initBehaviour(c); b)
  if titleText.len > 0: result.behaviours.set("text", toVariant(titleText))

proc newCollapsible*(titleText: string = "", collapsed: bool = true): Collapsible =
  result = Collapsible(collapsedVal: collapsed)
  setupCollapsible(result, collapsed, titleText)

proc collapsed*(self: Collapsible): bool {.inline.} = self.collapsedVal
proc `collapsed=`*(self: Collapsible, val: bool) {.inline.} =
  self.behaviours.set("collapsed", toVariant(val))
