## Renderer selector for `assets_impl` (see docs/BACKENDS.md): -d:nimuiRenderer=pixie|dom (default: pixie, dom on js).
import ./backend_select
when rendererName == "pixie":
  import ./renderer/pixie/assets_impl
  export assets_impl
elif rendererName == "dom":
  import ./renderer/dom/assets_impl
  export assets_impl
else:
  {.error: "unknown nimuiRenderer: " & rendererName.}
