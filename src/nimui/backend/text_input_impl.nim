## Renderer selector for `text_input_impl` (see docs/BACKENDS.md): -d:nimuiRenderer=pixie|dom (default: pixie, dom on js).
import ./backend_select
when rendererName == "pixie":
  import ./renderer/pixie/text_input_impl
  export text_input_impl
elif rendererName == "dom":
  import ./renderer/dom/text_input_impl
  export text_input_impl
else:
  {.error: "unknown nimuiRenderer: " & rendererName.}
