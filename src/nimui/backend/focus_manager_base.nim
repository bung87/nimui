## Low-level focus application adapter.

import ../core/component_base

type
  FocusManagerBase* = ref object of RootObj

method applyFocus*(self: FocusManagerBase, c: Component) {.base.} =
  discard

method unapplyFocus*(self: FocusManagerBase, c: Component) {.base.} =
  discard
