## Visual focus applicators decorating active and focused components.

import ../core/component
export component

type
  FocusApplicator* = ref object of RootObj
    enabled*: bool

proc newFocusApplicator*(): FocusApplicator =
  FocusApplicator(enabled: true)

method apply*(self: FocusApplicator, target: Component) {.base.} = discard
method unapply*(self: FocusApplicator, target: Component) {.base.} = discard

type
  StyleFocusApplicator* = ref object of FocusApplicator

proc newStyleFocusApplicator*(): StyleFocusApplicator =
  StyleFocusApplicator(enabled: true)

method apply*(self: StyleFocusApplicator, target: Component) =
  target.addClass(":active")

method unapply*(self: StyleFocusApplicator, target: Component) =
  target.removeClass(":active")
