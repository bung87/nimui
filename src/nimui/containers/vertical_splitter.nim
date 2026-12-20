## Vertical splitter (port of haxe.ui.containers.VerticalSplitter).

import std/options
import ./box
import ../core/component
export component
import ../layouts/vertical_layout
import ../layouts/layout as layoutMod
import ../events/mouse_event
import ./splitter
export splitter

type
  VerticalSplitter* = ref object of Splitter
  VerticalSplitterEvents* = ref object of SplitterEvents

method handleResize*(self: VerticalSplitterEvents, prev, next: Component, event: MouseEvent) =
  if prev.isNil or next.isNil: return
  let ucx = self.dragTotalCY
  var prevCX = self.dragPrevCY + (event.screenY - self.dragFromY)
  var nextCX = ucx - prevCX
  var prevMin = minHeightOf(prev)
  var nextMin = minHeightOf(next)
  let prevMax = maxHeightOf(prev)
  let nextMax = maxHeightOf(next)
  if prevMin + nextMin > ucx:
    let scale = if prevMin + nextMin > 0: ucx / (prevMin + nextMin) else: 0.0
    prevMin *= scale
    nextMin *= scale
  if prevCX < prevMin:
    prevCX = prevMin; nextCX = ucx - prevMin
  if nextCX < nextMin:
    prevCX = ucx - nextMin; nextCX = nextMin
  if prevMax.isSome and prevCX > prevMax.get():
    prevCX = prevMax.get(); nextCX = ucx - prevMax.get()
  if nextMax.isSome and nextCX > nextMax.get():
    prevCX = ucx - nextMax.get(); nextCX = nextMax.get()
  let after = usableAfterV(self.splitter.layout.usableSize().height, prev, next, prevCX, nextCX)
  if prev.percentHeight.isSome:
    prev.percentHeight = some(if after > 0: (prevCX / after) * 100 else: 0.0)
  else:
    prev.height = prevCX
  if next.percentHeight.isSome:
    next.percentHeight = some(if after > 0: (nextCX / after) * 100 else: 0.0)
  else:
    next.height = nextCX

proc newVerticalSplitter*(): VerticalSplitter =
  result = VerticalSplitter()
  result.layoutFactory = proc(): Layout = newVerticalLayout()
  result.setupSplitter("vertical-splitter-gripper", VerticalSplitterEvents(), "VerticalSplitter", "Splitter", "Box")
