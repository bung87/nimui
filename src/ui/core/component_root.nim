## Abstract operations every Component supports. Lets low-level modules
## (behaviours, validation manager) talk to a component without importing
## core/component_base (which would create an import cycle).

import ../util/variant
import ../events/ui_event
import ../validation/invalidation_flags
export variant.ComponentRoot

method validateComponent*(self: ComponentRoot, nextFrame: bool = true) {.base.} = discard
method updateComponentDisplay*(self: ComponentRoot) {.base.} = discard
method invalidateComponent*(self: ComponentRoot, flag: InvalidationFlag = InvalidationFlag.All, recursive: bool = false) {.base.} = discard
method invalidateComponentLayout*(self: ComponentRoot, recursive: bool = false) {.base.} = discard
method invalidateComponentData*(self: ComponentRoot, recursive: bool = false) {.base.} = discard
method dispatchEvent*(self: ComponentRoot, event: UIEvent) {.base.} = discard

proc isReady*(self: ComponentRoot): bool {.inline.} = self.componentReady
