## Renderer selector for `text_display_impl` (see docs/BACKENDS.md): -d:nimuiRenderer=pixie|dom (default: pixie, dom on js).
import ./backend_select
when rendererName == "pixie":
  import ./renderer/pixie/text_display_impl
  export text_display_impl
elif rendererName == "dom":
  import ./renderer/dom/text_display_impl
  export text_display_impl
else:
  {.error: "unknown nimuiRenderer: " & rendererName.}
