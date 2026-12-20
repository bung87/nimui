## Renderer selector for `component_graphics_impl` (see docs/BACKENDS.md): -d:nimuiRenderer=pixie|dom (default: pixie, dom on js).
import ./backend_select
when rendererName == "pixie":
  import ./renderer/pixie/component_graphics_impl
  export component_graphics_impl
elif rendererName == "dom":
  import ./renderer/dom/component_graphics_impl
  export component_graphics_impl
else:
  {.error: "unknown nimuiRenderer: " & rendererName.}
