## Base contract for composite control builders delegating sub-component management,
## child querying, spatial layouts, and style propagation.

import std/options
import ../styles/style
import ../layouts/layout as layoutMod
import ../backend/component_base
export component_base

proc newCompositeBuilder*(component: Component): CompositeBuilder =
  CompositeBuilder(component: component)

method create*(self: CompositeBuilder) {.base.} = discard
method destroy*(self: CompositeBuilder) {.base.} = discard
method onInitialize*(self: CompositeBuilder) {.base.} = discard
method onReady*(self: CompositeBuilder) {.base.} = discard

method show*(self: CompositeBuilder): bool {.base.} = false
method hide*(self: CompositeBuilder): bool {.base.} = false

method numComponents*(self: CompositeBuilder): Option[int] {.base.} = none(int)
method cssName*(self: CompositeBuilder): string {.base.} = ""

method addComponent*(self: CompositeBuilder, child: Component): Component {.base.} = nil
method addComponentAt*(self: CompositeBuilder, child: Component, index: int): Component {.base.} = nil
method removeComponent*(self: CompositeBuilder, child: Component, dispose: bool = true, invalidate: bool = true): Component {.base.} = nil
method removeComponentAt*(self: CompositeBuilder, index: int, dispose: bool = true, invalidate: bool = true): Component {.base.} = nil
method removeAllComponents*(self: CompositeBuilder, dispose: bool = true): bool {.base.} = false

method getComponentIndex*(self: CompositeBuilder, child: Component): int {.base.} = -1
method setComponentIndex*(self: CompositeBuilder, child: Component, index: int): Component {.base.} = nil
method getComponentAt*(self: CompositeBuilder, index: int): Component {.base.} = nil

method validateComponentLayout*(self: CompositeBuilder): bool {.base.} = false
method validateComponentData*(self: CompositeBuilder) {.base.} = discard
method applyStyle*(self: CompositeBuilder, style: Style) {.base.} = discard

method onComponentAdded*(self: CompositeBuilder, child: Component) {.base.} = discard
method onComponentRemoved*(self: CompositeBuilder, child: Component) {.base.} = discard

method findComponent*(self: CompositeBuilder, criteria: string, recursive: bool, searchType: string): Component {.base.} = nil
method findComponents*(self: CompositeBuilder, styleName: string, maxDepth: int): seq[Component] {.base.} = @[]

method isComponentClipped*(self: CompositeBuilder): bool {.base.} =
  if self.component.isNil: false else: not self.component.componentClipRect.isNil

method setLayout*(self: CompositeBuilder, value: Layout): Layout {.base.} = nil
