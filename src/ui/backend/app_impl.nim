## Platform selector for `app_impl` (see docs/BACKENDS.md): -d:nimuiPlatform=sdl|dom (default: sdl, dom on js).
import ./backend_select
when platformName == "sdl":
  when rendererName != "pixie": {.error: "platform sdl needs a raster renderer (nimuiRenderer=pixie)".}
  import ./platform/sdl/app_impl
  export app_impl
elif platformName == "dom":
  when rendererName != "dom": {.error: "platform dom needs nimuiRenderer=dom".}
  import ./platform/dom/app_impl
  export app_impl
else:
  {.error: "unknown nimuiPlatform: " & platformName.}
