## Renderer selector for `screen_impl` (see docs/BACKENDS.md): -d:nimuiRenderer=pixie|dom (default: pixie, dom on js).
import ./backend_select
when rendererName == "pixie":
  import ./renderer/pixie/screen_impl
  export screen_impl
elif rendererName == "dom":
  import ./renderer/dom/screen_impl
  export screen_impl
else:
  {.error: "unknown nimuiRenderer: " & rendererName.}
