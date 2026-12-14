## Renderer selector for `assets_base` (see docs/BACKENDS.md): -d:nimuiRenderer=pixie|dom (default: pixie, dom on js).
import ./backend_select
when rendererName == "pixie":
  import ./renderer/pixie/assets_base
  export assets_base
elif rendererName == "dom":
  import ./renderer/dom/assets_base
  export assets_base
else:
  {.error: "unknown nimuiRenderer: " & rendererName.}
