## DOM renderer entry points (same contract as the pixie renderer; there is no raster output because
## the browser composites the element tree itself).
import ../../../core/screen
import ../../frame_pump
export frame_pump
import ./component_impl

type
  FrameBuffer* = ref object           ## placeholder: nothing to present
  BackgroundColor* = int              ## 0xRRGGBB (applied by the host page)

const rasterOutput* = false

proc defaultBackground*(): BackgroundColor = 0xFFFFFF
proc newFrameBuffer*(w, h: int): FrameBuffer = FrameBuffer()

proc syncScreen*() =
  syncDom(screen.instance().rootComponents)

proc renderFrame*(fb: FrameBuffer, background: BackgroundColor) =
  syncScreen()
