## Renderer selector for `text_field` (see docs/BACKENDS.md): -d:nimuiRenderer=pixie|dom (default: pixie, dom on js).
import ./backend_select
when rendererName == "pixie":
  import ./renderer/pixie/text_field
  export text_field
elif rendererName == "dom":
  import ./renderer/dom/text_field
  export text_field
else:
  {.error: "unknown nimuiRenderer: " & rendererName.}
