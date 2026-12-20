## Screen surface container orchestrating component trees, layout invalidation, and DPI metrics.

import ../core/component_base
import ../core/interfaces
import ../backend/toolkit_options
import ../validation/invalidation_flags
export interfaces

type
  ScreenBase* = ref object of IComponentContainer
    rootComponents*: seq[Component]
    options*: ToolkitOptions
    title*: string
    width*: float
    height*: float
    dpi*: float

proc newScreenBase*(options: ToolkitOptions = newToolkitOptions()): ScreenBase =
  ScreenBase(
    rootComponents: @[],
    options: options,
    title: options.title,
    width: float(options.width),
    height: float(options.height),
    dpi: 96.0
  )

method addComponent*(self: ScreenBase, component: Component): Component =
  if component notin self.rootComponents:
    self.rootComponents.add(component)
  component

method removeComponent*(self: ScreenBase, component: Component, dispose: bool = true, invalidate: bool = true): Component =
  let idx = self.rootComponents.find(component)
  if idx != -1:
    self.rootComponents.delete(idx)
  component

method containsComponent*(self: ScreenBase, child: Component): bool =
  child in self.rootComponents

proc topComponent*(self: ScreenBase): Component =
  if self.rootComponents.len > 0:
    self.rootComponents[^1]
  else:
    nil

proc invalidateAll*(self: ScreenBase, flags: InvalidationFlags = InvalidationAll) =
  # Trigger re-layout / re-draw across all roots
  discard
