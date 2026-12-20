## Absolute layout that leaves component positions untouched at explicit coordinates.

import ../geom/size as geomSize
import ../backend/component_base
import ./default_layout
export default_layout

type
  AbsoluteLayout* = ref object of DefaultLayout

proc newAbsoluteLayout*(): AbsoluteLayout =
  AbsoluteLayout()

method repositionChildren*(self: AbsoluteLayout) =
  # Absolute positions are managed directly by explicit x/y coordinates
  discard

method calcAutoSize*(self: AbsoluteLayout, exclusions: seq[Component] = @[]): Size =
  let s = procCall self.DefaultLayout.calcAutoSize(exclusions)
  # Absolute layouts incorporate starting offset bounds
  s
