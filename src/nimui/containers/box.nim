## Foundational container component supporting layouts, data-binding, and item-renderer cloning.

import std/[tables, options]
import ../core/component
export component
import ../core/interfaces
import ../core/composite_builder
import ../data/data_source
import ../data/array_data_source
import ../layouts/layout as layoutMod
import ../layouts/default_layout
import ../layouts/layout_factory
import ../styles/style
import ../util/variant
import ../events/ui_event
import ../behaviours/behaviour
import ../behaviours/data_behaviour
import ../behaviours/default_behaviour
export data_behaviour

type
  ItemRenderer* = ref object of Box
    autoRegisterInteractiveEvents*: bool
    recursiveStyling*: bool
    allowLayoutProperties*: bool
    maxRecursionLevel*: int
    allowHover*: bool
    itemData*: Variant
    itemIndex*: int
    changeHandler*: proc(e: UIEvent) {.closure.}   ## registered on the interactive children (see item_renderer.nim)
    updatingValues*: bool                        ## true while the data is being pushed into the children

  Box* = ref object of Component
    layoutNameVal*: string
    itemRendererVal*: ItemRenderer
    cacheItemRenderersVal*: bool
    rendererFactoryFn*: proc(): ItemRenderer {.closure.}
    hasDataSourceVal*: bool
    cachedItemRenderers: seq[ItemRenderer]

  BoxBuilder* = ref object of CompositeBuilder

var itemRendererFactory*: proc(): ItemRenderer {.nimcall.} = nil

var gRendererTemplates: seq[(Component, proc(): ItemRenderer {.closure.})]
proc setRendererTemplate*(owner: Component, fn: proc(): ItemRenderer {.closure.}) =
  ## `<item-renderer>` template of a list/table/tree (Haxe clones the template per row)
  for i in 0 ..< gRendererTemplates.len:
    if gRendererTemplates[i][0] == owner:
      gRendererTemplates[i][1] = fn
      return
  gRendererTemplates.add (owner, fn)
proc rendererTemplate*(owner: Component): proc(): ItemRenderer {.closure.} =
  for (o, fn) in gRendererTemplates:
    if o == owner: return fn
  nil

var gCellTemplates: seq[(Component, proc(): ItemRenderer {.closure.})]
proc addCellTemplate*(owner: Component, fn: proc(): ItemRenderer {.closure.}) =
  ## every `<item-renderer>` child of a TableView is one cell template (Haxe CompoundItemRenderer children)
  gCellTemplates.add (owner, fn)
proc clearCellTemplates*(owner: Component) =
  var keep: seq[(Component, proc(): ItemRenderer {.closure.})]
  for t in gCellTemplates:
    if t[0] != owner: keep.add t
  gCellTemplates = keep
proc cellTemplates*(owner: Component): seq[proc(): ItemRenderer {.closure.}] =
  for (o, fn) in gCellTemplates:
    if o == owner: result.add fn

proc newBox*(): Box

# Builder implementation
# --- forward declarations (auto) ---
proc syncChildren(self: BoxBuilder)
method validateComponentData*(self: BoxBuilder)
method addComponent*(self: BoxBuilder, child: Component): Component
proc layoutName*(self: Box): string {.inline.}
proc `layoutName=`*(self: Box, name: string)
proc itemRenderer*(self: Box): ItemRenderer {.inline.}
proc `itemRenderer=`*(self: Box, r: ItemRenderer)
proc dataSource*(self: Component): DataSource[Variant]
proc `dataSource=`*(self: Component, ds: DataSource[Variant])
proc newBoxBuilder*(box: Box): BoxBuilder =
  BoxBuilder(component: box)

proc syncChildren(self: BoxBuilder) =
  let b = Box(self.component)
  if not b.hasDataSourceVal: return

  let ds = b.behaviours.get("dataSource").dsVal
  if ds.isNil: return
  let source = DataSource[Variant](ds)

  var r = b.itemRendererVal
  if r.isNil:
    r = findComponent[ItemRenderer](b, "")
    if r.isNil:
      # an <item-renderer> child registered as a factory (not added as a template component) is enough
      if b.rendererFactoryFn.isNil: return
    else:
      b.itemRendererVal = r
      r.includeInLayout = false
      r.hidden = true

  let childRenderers = findComponents[ItemRenderer](b, "", maxDepth = 1)

  for i in 0 ..< source.size():
    let item = source.getItem(i)
    var renderer: ItemRenderer = nil

    for cr in childRenderers:
      if cr.itemData == item:
        renderer = cr
        break

    if renderer.isNil:
      renderer = (if not b.rendererFactoryFn.isNil: b.rendererFactoryFn() else: itemRendererFactory())
      discard b.addComponent(renderer)

    renderer.itemIndex = i
    b.setComponentIndex(renderer, i)
    renderer.itemData = item

method validateComponentData*(self: BoxBuilder) =
  self.syncChildren()

method addComponent*(self: BoxBuilder, child: Component): Component =
  let b = Box(self.component)
  if child of ItemRenderer and b.itemRendererVal.isNil:
    if b.hasDataSourceVal:
      b.itemRendererVal = ItemRenderer(child)
      b.itemRendererVal.hidden = true
      b.itemRendererVal.includeInLayout = false
      b.invalidateComponentData()
      return child
  procCall self.CompositeBuilder.addComponent(child)

# Behaviours
type
  BoxDataSourceBehaviour* = ref object of DataBehaviour

method set*(self: BoxDataSourceBehaviour, value: Variant) =
  procCall self.DataBehaviour.set(value)
  let b = Box(self.component)
  if not value.isNull and not value.dsVal.isNil:
    b.hasDataSourceVal = true
    let ds = DataSource[Variant](value.dsVal)
    ds.onDataSourceChange = proc() = b.invalidateComponentData()
  else:
    b.hasDataSourceVal = false
    b.removeAllComponents()
  b.invalidateComponentData()

method validateData*(self: BoxDataSourceBehaviour) =
  let b = Box(self.component)
  if not b.compositeBuilder.isNil:
    b.compositeBuilder.validateComponentData()

proc registerBoxBehaviours*(self: Box) =
  # subclasses (HBox, VBox, Grid, ...) are initialised without the factory newBox installs, so a Box with a
  # data source would never create its item renderers: give them the standard builder here
  if self.compositeBuilder.isNil:
    self.compositeBuilder = newBoxBuilder(self)
  self.behaviours.register("dataSource", proc(c: ComponentRoot): Behaviour =
    let b = BoxDataSourceBehaviour(); b.initBehaviour(c); b
  )
  self.behaviours.register("icon", proc(c: ComponentRoot): Behaviour =
    let b = DefaultBehaviour(); b.initBehaviour(c); b
  )
  self.behaviours.register("cacheItemRenderers", proc(c: ComponentRoot): Behaviour =
    let b = DefaultBehaviour(); b.initBehaviour(c); b
  , toVariant(true))

proc newBox*(): Box =
  result = Box(
    layoutNameVal: "default",
    itemRendererVal: nil,
    cacheItemRenderersVal: true,
    hasDataSourceVal: false,
    cachedItemRenderers: @[]
  )
  result.layoutFactory = proc(): Layout = newDefaultLayout()
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder = newBoxBuilder(Box(c))
  result.initComponent("Box")
  result.addTypeClasses("Box")
  result.registerBoxBehaviours()


proc layoutName*(self: Box): string {.inline.} = self.layoutNameVal
proc `layoutName=`*(self: Box, name: string) =
  if self.layoutNameVal == name: return
  self.layoutNameVal = name
  self.layout = createFromName(name)
  self.layout.component = self
  self.invalidateComponentLayout()

proc itemRenderer*(self: Box): ItemRenderer {.inline.} = self.itemRendererVal
proc `itemRenderer=`*(self: Box, r: ItemRenderer) =
  if self.itemRendererVal != r:
    self.itemRendererVal = r
    self.invalidateComponentLayout()

proc dataSource*(self: Component): DataSource[Variant] =
  let v = self.behaviours.get("dataSource")
  if not v.isNull and not v.dsVal.isNil:
    DataSource[Variant](v.dsVal)
  else:
    nil

proc `dataSource=`*(self: Component, ds: DataSource[Variant]) =
  var v = newVariant()
  v = Variant(kindVal: vkDataSource, dsVal: RootRef(ds))
  self.behaviours.set("dataSource", v)
