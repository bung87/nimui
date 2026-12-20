import ./focus_manager_base
import ../core/component_base
export focus_manager_base

type
  FocusManagerImpl* = ref object of FocusManagerBase

method applyFocus*(self: FocusManagerImpl, c: Component) =
  procCall self.FocusManagerBase.applyFocus(c)

method unapplyFocus*(self: FocusManagerImpl, c: Component) =
  procCall self.FocusManagerBase.unapplyFocus(c)
