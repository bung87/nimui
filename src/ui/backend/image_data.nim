## Renderer selector for `image_data` (see docs/BACKENDS.md): -d:nimuiRenderer=pixie|dom (default: pixie, dom on js).
import ./backend_select
when rendererName == "pixie":
  import ./renderer/pixie/image_data
  export image_data
elif rendererName == "dom":
  import ./renderer/dom/image_data
  export image_data
else:
  {.error: "unknown nimuiRenderer: " & rendererName.}
