## Renderer selector for `font_data` (see docs/BACKENDS.md): -d:nimuiRenderer=pixie|dom (default: pixie, dom on js).
import ./backend_select
when rendererName == "pixie":
  import ./renderer/pixie/font_data
  export font_data
elif rendererName == "dom":
  import ./renderer/dom/font_data
  export font_data
else:
  {.error: "unknown nimuiRenderer: " & rendererName.}
