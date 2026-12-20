## Virtual layout arranging pooled renderers vertically according to scroll offset.

import std/[options, math]
import ../geom/size as geomSize
import ../geom/rectangle
import ../core/component
export component
import ../core/item_renderer
import ../components/scroll
import ../components/vertical_scroll
import ./virtual_layout
import ../data/data_source
import ../util/variant
export virtual_layout

type
  VerticalVirtualLayout* = ref object of VirtualLayout

proc isVariable(self: VerticalVirtualLayout): bool =
  self.component.behaviours.get("variableItemSize").toBool()

proc cachedSize(self: VerticalVirtualLayout, i: int): float =
  if i >= 0 and i < self.sizeCache.len: self.sizeCache[i] else: 0.0

proc setCachedSize(self: VerticalVirtualLayout, i: int, v: float) =
  while self.sizeCache.len <= i: self.sizeCache.add 0.0
  self.sizeCache[i] = v

proc isIndexVisible(self: VerticalVirtualLayout, i: int): bool =
  i >= self.firstIndex and i <= self.lastIndex

proc newVerticalVirtualLayout*(): VerticalVirtualLayout =
  result = VerticalVirtualLayout()
  result.initVirtualLayout()

method repositionChildren*(self: VerticalVirtualLayout) =
  procCall self.VirtualLayout.repositionChildren()
  let cont = self.contents()
  if cont.isNil or self.component.isNil: return

  let itemH = self.itemHeight()
  let vSpacing = self.verticalSpacing()
  let vscroll = findComponent[VerticalScroll](self.component, "", recursive = false)
  let vpos = if not vscroll.isNil: vscroll.pos else: 0.0

  let isVirtual = self.component.behaviours.get("virtual").toBool()
  if isVirtual:
    if self.isVariable():
      var pos = -vpos
      for i in 0 ..< self.lastIndex:
        if i >= self.firstIndex and i - self.firstIndex < cont.childComponents.len:
          let c = cont.childComponents[i - self.firstIndex]
          c.top = pos
          c.left = self.paddingLeft()
        let size = self.cachedSize(i)
        pos += (if size != 0.0: size else: itemH) + vSpacing
    else:
      var n = self.firstIndex
      for child in cont.childComponents:
        child.top = (float(n) * (itemH + vSpacing)) - vpos
        child.left = self.paddingLeft()
        inc n

method calculateRangeVisible*(self: VerticalVirtualLayout) =
  let cont = self.contents()
  let ds = self.dataSource()
  if cont.isNil or ds.isNil or self.component.isNil: return

  let vSpacing = self.verticalSpacing()
  let itemH = self.itemHeight()
  let vscroll = findComponent[VerticalScroll](self.component, "", recursive = false)
  let vpos = if not vscroll.isNil: vscroll.pos else: 0.0

  let viewportH = self.component.height() - self.verticalConstraintModifier()
  var visibleCount = 0
  if self.isVariable():
    # Haxe: walk the (cached) row sizes; sizes of rows that were never rendered are estimated with itemHeight.
    # DEVIATION: cached sizes of rendered rows are refreshed every pass (wrapped text changes height after the first
    # measurement), and extra layout passes are only requested while new information arrives (capped).
    var totalSize = 0.0
    var learned = false
    var unknown = false
    var newFirst = -1
    for i in 0 ..< ds.size():
      var size = self.cachedSize(i)
      let ci = i - self.firstIndex
      if self.firstIndex >= 0 and ci >= 0 and ci < cont.childComponents.len:
        let c = cont.childComponents[ci]
        if not c.isNil and c.componentHeight() > 0:
          if abs(c.componentHeight() - size) > 0.5: learned = true
          self.setCachedSize(i, c.componentHeight())
          size = c.componentHeight()
      if size == 0.0:
        unknown = true; size = itemH
      size += vSpacing
      if newFirst == -1:
        if totalSize + size > vpos:
          newFirst = i
          totalSize += size - vpos
          inc visibleCount
        else: totalSize += size
      else:
        if totalSize + size > viewportH: break
        inc visibleCount
        totalSize += size
    if (learned or unknown) and self.sizePasses < 4:
      inc self.sizePasses
      self.component.invalidateComponentLayout()
    elif not (learned or unknown): self.sizePasses = 0
    self.firstIndex = max(0, newFirst)
    self.lastIndex = min(ds.size(), self.firstIndex + visibleCount + 1)
  else:
    visibleCount = int(ceil(viewportH / (itemH + vSpacing)))
    self.firstIndex = max(0, int(floor(vpos / (itemH + vSpacing))))
    self.lastIndex = min(ds.size(), self.firstIndex + visibleCount + 2)

  let bSize = self.borderSize()
  cont.componentClipRect = newRectangle(0.0, 0.0, cont.width(), max(0.0, viewportH - bSize * 2.0))

method updateScroll*(self: VerticalVirtualLayout) =
  let ds = self.dataSource()
  if ds.isNil or self.component.isNil: return

  let vscroll = findComponent[VerticalScroll](self.component, "", recursive = false)
  if vscroll.isNil: return

  var uSize = self.usableSize()
  uSize.height -= self.verticalConstraintModifier()
  let dataSize = ds.size()
  let itemH = self.itemHeight()
  let vSpacing = self.verticalSpacing()

  var scrollMax = 0.0
  if self.isVariable():
    scrollMax = -uSize.height
    for i in 0 ..< dataSize:
      var size = self.cachedSize(i)
      if size == 0.0: size = itemH
      scrollMax += size + vSpacing + self.verticalConstraintModifier()
  else:
    let totalContentH = float(dataSize) * itemH + float(max(0, dataSize - 1)) * vSpacing
    scrollMax = totalContentH - uSize.height
  scrollMax = max(0.0, scrollMax)

  vscroll.max = scrollMax
  vscroll.pageSize = if scrollMax + uSize.height > 0: (uSize.height / (scrollMax + uSize.height)) * scrollMax else: 0.0

proc totalContentHeight*(self: VerticalVirtualLayout): float =
  ## itemCount * itemHeight (+ spacing): the full virtual content height (Haxe VerticalVirtualLayout.updateScroll)
  let ds = self.dataSource()
  let n = if ds.isNil: 0 else: ds.size()
  if n <= 0: return 0.0
  if self.isVariable():
    let itemH = self.itemHeight()
    for i in 0 ..< n:
      let sz = self.cachedSize(i)
      result += (if sz != 0.0: sz else: itemH)
    return result + float(n - 1) * self.verticalSpacing()
  float(n) * self.itemHeight() + float(n - 1) * self.verticalSpacing()

method calcAutoSize*(self: VerticalVirtualLayout, exclusions: seq[Component] = @[]): Size =
  result = procCall self.VirtualLayout.calcAutoSize(exclusions)
  let count = self.itemCount()
  if count > 0 and self.component.autoHeight:
    let itemH = self.itemHeight()
    let vSpacing = self.verticalSpacing()
    result.height = float(count) * itemH + float(count - 1) * vSpacing + self.paddingTop() + self.paddingBottom() + self.borderSize() * 2.0
