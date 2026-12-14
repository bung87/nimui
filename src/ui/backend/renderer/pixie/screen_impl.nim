## Pixie renderer entry points. Together with `frame_pump` this is everything a platform needs:
##   FrameBuffer / newFrameBuffer / renderFrame / framePixels  (raster output the platform presents)
import pixie
import ../../../core/screen
import ../../frame_pump
export frame_pump
import ./component_impl

type
  FrameBuffer* = pixie.Image          ## RGBA8 raster, straight from pixie
  BackgroundColor* = ColorRGBX

const rasterOutput* = true            ## this renderer produces pixels a platform has to present

proc defaultBackground*(): BackgroundColor = rgbx(255, 255, 255, 255)
proc newFrameBuffer*(w, h: int): FrameBuffer = newImage(w, h)
proc frameWidth*(fb: FrameBuffer): int = fb.width
proc frameHeight*(fb: FrameBuffer): int = fb.height
proc frameStride*(fb: FrameBuffer): int = fb.width * 4
proc framePixels*(fb: FrameBuffer): pointer = cast[pointer](addr fb.data[0])

proc renderScreen*(target: pixie.Image, background: ColorRGBX = rgbx(255, 255, 255, 255)) =
  target.fill(background)
  for root in screen.instance().rootComponents:
    renderTo(root, target)

proc renderFrame*(fb: FrameBuffer, background: BackgroundColor) =
  renderScreen(fb, background)
