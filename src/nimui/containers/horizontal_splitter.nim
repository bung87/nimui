## Horizontal splitter (port of haxe.ui.containers.HorizontalSplitter).

import std/options
import ./box
import ../core/component
export component
import ../layouts/horizontal_layout
import ../layouts/layout as layoutMod
import ../events/mouse_event
import ./splitter
export splitter

type
  HorizontalSplitter* = ref object of Splitter
  HorizontalSplitterEvents* = ref object of SplitterEvents

method handleResize*(self: HorizontalSplitterEvents, prev, next: Component, event: MouseEvent) =
  if prev.isNil or next.isNil: return
  let ucx = self.dragTotalCX
  var prevCX = self.dragPrevCX + (event.screenX - self.dragFromX)
  var nextCX = ucx - prevCX
  var prevMin = minWidthOf(prev)
  var nextMin = minWidthOf(next)
  let prevMax = maxWidthOf(prev)
  let nextMax = maxWidthOf(next)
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
  let after = usableAfter(self.splitter.layout.usableSize().width, prev, next, prevCX, nextCX)
  if prev.percentWidth.isSome:
    prev.percentWidth = some(if after > 0: (prevCX / after) * 100 else: 0.0)
  else:
    prev.width = prevCX
  if next.percentWidth.isSome:
    next.percentWidth = some(if after > 0: (nextCX / after) * 100 else: 0.0)
  else:
    next.width = nextCX

proc newHorizontalSplitter*(): HorizontalSplitter =
  result = HorizontalSplitter()
  result.layoutFactory = proc(): Layout = newHorizontalLayout()
  result.setupSplitter("horizontal-splitter-gripper", HorizontalSplitterEvents(), "HorizontalSplitter", "Splitter", "Box")
