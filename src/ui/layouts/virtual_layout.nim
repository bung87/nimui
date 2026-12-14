## Virtualized scroll layout allocating and recycling a minimal pool of ItemRenderers
## to display large collections with constant memory usage.

import std/[options, tables]
import ../geom/size as geomSize
import ../geom/rectangle
import ../core/component
export component
import ../core/interfaces
import ../core/item_renderer
import ../core/basic_item_renderer
import ../containers/box
import ../data/data_source
import ../util/variant
import ../events/ui_event
import ./scroll_view_layout
export scroll_view_layout

type
  VirtualLayout* = ref object of ScrollViewLayout
    firstIndex*: int
    lastIndex*: int
    rendererPool*: seq[ItemRenderer]
    rendererFactory*: proc(): ItemRenderer {.closure.}   ## row factory (TableView); overrides Box.rendererFactoryFn
    sizeCache*: seq[float]
    sizePasses*: int          ## consecutive extra layout passes requested while row sizes were still being learned
    firstPass*: bool
    lastItemRenderer*: ItemRenderer

proc initVirtualLayout*(self: VirtualLayout) =
  self.autoHideScrolls = false
  self.firstIndex = -1
  self.lastIndex = -1
  self.rendererPool = @[]
  self.sizeCache = @[]
  self.firstPass = true
  self.lastItemRenderer = nil

proc newVirtualLayout*(): VirtualLayout =
  result = VirtualLayout()
  result.initVirtualLayout()

proc contents*(self: VirtualLayout): Component =
  findComponent[Component](self.component, "scrollview-contents", recursive = false)

proc dataSource*(self: VirtualLayout): DataSource[Variant] =
  let box = self.component
  let v = box.behaviours.get("dataSource")
  if not v.isNull and not v.dsVal.isNil:
    DataSource[Variant](v.dsVal)
  else:
    nil

proc itemWidth*(self: VirtualLayout): float =
  let w = self.component.behaviours.get("itemWidth").toNumber()
  if w > 0: return w
  let cont = self.contents()
  if not cont.isNil and cont.childComponents.len > 0:
    let cw = cont.childComponents[0].width()
    if cw > 0: return cw
  1.0

proc itemHeight*(self: VirtualLayout): float =
  let h = self.component.behaviours.get("itemHeight").toNumber()
  if h > 0: return h
  let cont = self.contents()
  if not cont.isNil and cont.childComponents.len > 0:
    let ch = cont.childComponents[0].height()
    if ch > 0: return ch
  25.0

proc itemCount*(self: VirtualLayout): int =
  let c = self.component.behaviours.get("itemCount").toInt()
  if c >= 0: c else: (if not self.dataSource().isNil: self.dataSource().size() else: 0)

method calculateRangeVisible*(self: VirtualLayout) {.base.} = discard
method updateScroll*(self: VirtualLayout) {.base.} = discard

method verticalConstraintModifier*(self: VirtualLayout): float {.base.} = 0.0

proc isRendererVisible*(self: VirtualLayout, renderer: Component): bool =
  if renderer.isNil or self.component.isNil: return false
  renderer.top < self.component.height() and
    renderer.top + renderer.height() >= 0.0 and
    renderer.left < self.component.width() and
    renderer.left + renderer.width() >= 0.0

proc getRenderer*(self: VirtualLayout, index: int): ItemRenderer =
  var instance: ItemRenderer = nil
  if self.rendererPool.len > 0:
    instance = self.rendererPool.pop()
  else:
    let host = self.component
    if not self.rendererFactory.isNil:
      instance = self.rendererFactory()
    elif host of Box and not Box(host).rendererFactoryFn.isNil:
      instance = Box(host).rendererFactoryFn()
    elif not rendererTemplate(host).isNil:
      instance = rendererTemplate(host)()
      if instance.percentWidth.isNone and instance.width() <= 0:
        instance.percentWidth = 100.0     # rows fill the list unless the template says otherwise
    else:
      instance = newBasicItemRenderer()

  instance.itemIndex = index
  if not self.component.hidden:
    instance.show()
  instance

proc removeRenderer*(self: VirtualLayout, renderer: ItemRenderer, dispose: bool = true) =
  if renderer.isNil: return
  let cont = self.contents()
  if not cont.isNil:
    discard cont.removeComponent(renderer, dispose = false)

  self.rendererPool.add(renderer)
  renderer.itemIndex = -1

proc removeInvisibleRenderers*(self: VirtualLayout) =
  let cont = self.contents()
  if cont.isNil: return

  if self.firstIndex >= 0:
    while cont.childComponents.len > 0 and not self.isRendererVisible(cont.childComponents[0]):
      self.removeRenderer(ItemRenderer(cont.childComponents[0]), dispose = false)
      inc self.firstIndex

  if self.lastIndex >= 0:
    while cont.childComponents.len > 0 and not self.isRendererVisible(cont.childComponents[^1]):
      self.removeRenderer(ItemRenderer(cont.childComponents[^1]), dispose = false)
      dec self.lastIndex

proc refreshNonVirtualData*(self: VirtualLayout) =
  let ds = self.dataSource()
  let cont = self.contents()
  if ds.isNil or cont.isNil: return

  for n in 0 ..< ds.size():
    let data = ds.getItem(n)
    var item: ItemRenderer = nil

    if n < cont.childComponents.len:
      item = ItemRenderer(cont.childComponents[n])
      if item.data == data:
        item.invalidateComponentData()
        continue
    else:
      item = self.getRenderer(n)
      discard cont.addComponent(item)

    let className = if n mod 2 == 0: "even" else: "odd"
    let inverseName = if n mod 2 == 0: "odd" else: "even"
    item.removeClass(inverseName)
    item.addClass(className)

    item.itemIndex = n
    item.data = data

  while cont.childComponents.len > ds.size():
    let last = ItemRenderer(cont.childComponents[^1])
    self.removeRenderer(last, dispose = true)

proc refreshVirtualData*(self: VirtualLayout) =
  let ds = self.dataSource()
  let cont = self.contents()
  if ds.isNil or cont.isNil: return

  self.removeInvisibleRenderers()
  self.calculateRangeVisible()
  self.updateScroll()

  var i = 0
  for n in self.firstIndex ..< self.lastIndex:
    if n < 0 or n >= ds.size(): continue
    let data = ds.getItem(n)

    var item: ItemRenderer = nil
    if cont.childComponents.len <= i:
      item = self.getRenderer(n)
      discard cont.addComponent(item)
    else:
      item = ItemRenderer(cont.childComponents[i])
      item.itemIndex = n

    let className = if n mod 2 == 0: "even" else: "odd"
    let inverseName = if n mod 2 == 0: "odd" else: "even"
    item.removeClass(inverseName)
    item.addClass(className)

    item.data = data
    inc i

  while cont.childComponents.len > i:
    let last = ItemRenderer(cont.childComponents[^1])
    self.removeRenderer(last, dispose = false)

method refresh*(self: VirtualLayout) =
  let ds = self.dataSource()
  if not ds.isNil:
    let isVirtual = self.component.behaviours.get("virtual").toBool()
    if not isVirtual:
      self.refreshNonVirtualData()
    else:
      self.refreshVirtualData()
  procCall self.ScrollViewLayout.refresh()
