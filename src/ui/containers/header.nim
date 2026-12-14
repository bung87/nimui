## Header container synchronizing column heights and sorting event broadcasts.

import std/options
import ./hbox
import ../components/column
import ../core/composite_builder
import ../layouts/horizontal_layout
import ../layouts/layout as layoutMod
import ../events/sort_event
import ../constants/sort_direction
import ../events/event_type
export horizontal_layout
export hbox

type
  Header* = ref object of HBox

  HeaderLayout* = ref object of HorizontalLayout
  HeaderBuilder* = ref object of CompositeBuilder

# --- forward declarations (auto) ---
proc newHeaderLayout*(): HeaderLayout =
  result = HeaderLayout()
  result.calcFullWidths = true
  result.roundFullWidths = true

method resizeChildren*(self: HeaderLayout)
method onComponentAdded*(self: HeaderBuilder, child: Component)
method resizeChildren*(self: HeaderLayout) =
  procCall self.HorizontalLayout.resizeChildren()
  var maxH = 0.0
  for child in self.component.childComponents:
    if child.includeInLayout and child.height() > maxH:
      maxH = child.height()

  for child in self.component.childComponents:
    if child of Column and child.includeInLayout:
      child.height = maxH

proc newHeaderBuilder*(header: Header): HeaderBuilder =
  HeaderBuilder(component: header)

method onComponentAdded*(self: HeaderBuilder, child: Component) =
  if child of Column:
    let col = Column(child)
    col.registerEvent(EventSortChanged, proc(e: SortEvent) =
      for other in self.component.childComponents:
        if other of Column and other != col:
          Column(other).sortDirection = none(SortDirection)
      var ev = newSortEvent(EventSortChanged)
      ev.direction = e.direction
      self.component.dispatch(ev, ComponentRoot(col))
    )

proc newHeader*(): Header =
  result = Header()
  result.layoutFactory = proc(): Layout = newHeaderLayout()
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder = newHeaderBuilder(Header(c))
  result.initComponent("Header", "HBox", "Box")
  result.addTypeClasses("Header", "HBox", "Box")
  Box(result).registerBoxBehaviours()
