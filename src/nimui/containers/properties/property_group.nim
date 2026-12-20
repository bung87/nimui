## Collapsible group of Property rows (port of haxe.ui.containers.properties.PropertyGroup):
## top-level groups start expanded, nested ones collapsed; property labels are indented by depth.

import ../../core/component
export component
import ../../core/composite_builder
import ../../containers/collapsible
import ./property

type
  PropertyGroup* = ref object of Collapsible
  PropertyGroupBuilder* = ref object of CollapsibleBuilder
  PropertyGroupLayout* = ref object of CollapsibleLayout

method onInitialize*(self: PropertyGroupBuilder) =
  procCall self.CollapsibleBuilder.onInitialize()
  Collapsible(self.component).collapsed = collapsibleDepth(self.component) != 0

method applyIndent*(self: PropertyGroupLayout, content: Component, depth: int) =
  if content.isNil: return
  for property in content.findComponents[:Property](maxDepth = 1):
    let label = findComponent[Component](property, "property-label-container", true)
    if not label.isNil: label.paddingLeft = float(depth + 1) * 16.0

proc newPropertyGroup*(titleText: string = ""): PropertyGroup =
  result = PropertyGroup()
  result.layoutFactory = proc(): Layout = PropertyGroupLayout()
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder =
    PropertyGroupBuilder(component: c, header: nil, content: nil)
  setupCollapsible(result, true, titleText, "PropertyGroup", "Collapsible", "Box")
