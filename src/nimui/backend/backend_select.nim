## Compile-time backend selection. A backend is a pairing of a *platform* (window, events, present,
## clipboard, dialogs) and a *renderer* (how components become pixels / DOM).
##   -d:nimuiPlatform=sdl|dom      default: sdl (native), dom (js target)
##   -d:nimuiRenderer=pixie|dom    default: pixie (native), dom (js target)
const
  platformName* {.strdefine: "nimuiPlatform".} = (when defined(js): "dom" else: "sdl")
  rendererName* {.strdefine: "nimuiRenderer".} = (when defined(js): "dom" else: "pixie")
  rendererDom* = rendererName == "dom"       ## true when the active renderer is the browser DOM tree

# validate the names once, here, so a typo is reported as a typo (not as a pairing problem)
when rendererName notin ["pixie", "dom"]:
  {.error: "unknown nimuiRenderer: " & rendererName & " (expected pixie or dom)".}
when platformName notin ["sdl", "dom"]:
  {.error: "unknown nimuiPlatform: " & platformName & " (expected sdl or dom)".}
