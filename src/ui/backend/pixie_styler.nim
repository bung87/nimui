## Renderer selector for `pixie_styler` (see docs/BACKENDS.md): -d:nimuiRenderer=pixie|dom (default: pixie, dom on js).
import ./backend_select
when rendererName == "pixie":
  import ./renderer/pixie/pixie_styler
  export pixie_styler
elif rendererName == "dom":
  import ./renderer/dom/pixie_styler
  export pixie_styler
else:
  {.error: "unknown nimuiRenderer: " & rendererName.}
