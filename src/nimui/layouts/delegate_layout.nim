## Delegated layout allowing external procedural providers to compute dimensions.

import std/[options, tables, strutils]
import ../geom/size as geomSize
import ../backend/component_base
import ./default_layout
export default_layout

type
  DelegateLayoutSize* = ref object of RootObj
    component*: Component
    config*: Table[string, string]

proc newDelegateLayoutSize*(): DelegateLayoutSize =
  DelegateLayoutSize(component: nil, config: initTable[string, string]())

method width*(self: DelegateLayoutSize): float {.base.} = 0.0
method height*(self: DelegateLayoutSize): float {.base.} = 0.0
method usableWidthModifier*(self: DelegateLayoutSize): float {.base.} = 0.0
method usableHeightModifier*(self: DelegateLayoutSize): float {.base.} = 0.0

proc getBool*(self: DelegateLayoutSize, name: string, defaultValue: bool = false): bool =
  let val = self.config.getOrDefault(name, "")
  if val.len == 0: defaultValue else: val.toLowerAscii() in ["true", "1", "yes"]

type
  DelegateLayout* = ref object of DefaultLayout
    delegateSize*: DelegateLayoutSize

proc newDelegateLayout*(size: DelegateLayoutSize = nil): DelegateLayout =
  result = DelegateLayout(delegateSize: size)

method calcAutoSize*(self: DelegateLayout, exclusions: seq[Component] = @[]): Size =
  if self.delegateSize.isNil:
    return procCall self.DefaultLayout.calcAutoSize(exclusions)

  self.delegateSize.component = self.component
  var cx = self.delegateSize.width()
  var cy = self.delegateSize.height()

  if self.delegateSize.getBool("includePadding", false):
    cx += self.paddingLeft() + self.paddingRight()
    cy += self.paddingTop() + self.paddingBottom()

  newSize(cx, cy)

method usableSize*(self: DelegateLayout): Size =
  let size = procCall self.DefaultLayout.usableSize()
  if not self.delegateSize.isNil:
    self.delegateSize.component = self.component
    size.width -= self.delegateSize.usableWidthModifier()
    size.height -= self.delegateSize.usableHeightModifier()
  size
