## Renderer selector for `pixie_text` (see docs/BACKENDS.md): -d:nimuiRenderer=pixie|dom (default: pixie, dom on js).
import ./backend_select
when rendererName == "pixie":
  import ./renderer/pixie/pixie_text
  export pixie_text
elif rendererName == "dom":
  import ./renderer/dom/pixie_text
  export pixie_text
else:
  {.error: "unknown nimuiRenderer: " & rendererName.}
