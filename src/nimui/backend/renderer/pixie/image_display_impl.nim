## Pixie implementation of ImageDisplay (port of kha ImageDisplayImpl.hx).
import pixie
import ../../../core/component_base
import ../../../core/image_display
import ../../image_data
import ../../../styles/composite_style_sheet   # styleScale

method validateData*(self: ImageDisplay) =
  if not self.imageInfoVal.data.isNil:
    self.buffer = self.imageInfoVal.data.image
    var w = float(self.imageInfoVal.width)
    var h = float(self.imageInfoVal.height)
    if self.isSubImage:
      w = self.sw; h = self.sh
    # natural size follows the UI scale (HiDPI): a 16 px icon is drawn 32 px at scale 2 (an @2x file is already half-size here)
    if self.imageWidthVal <= 0: self.imageWidthVal = w * styleScale
    if self.imageHeightVal <= 0: self.imageHeightVal = h * styleScale
    if self.isSubImage:
      self.imageWidthVal = w * styleScale
      self.imageHeightVal = h * styleScale
    if h > 0: self.aspectRatio = w / h
  else:
    self.buffer = nil
    self.imageWidthVal = 0
    self.imageHeightVal = 0

proc scaled*(self: ImageDisplay): bool =
  if self.imageInfoVal.data.isNil: return false
  self.imageWidthVal != float(self.imageInfoVal.width) or self.imageHeightVal != float(self.imageInfoVal.height)

proc subImage*(self: ImageDisplay, sx, sy, sw, sh: float) =
  self.isSubImage = true
  self.sx = sx; self.sy = sy; self.sw = sw; self.sh = sh

proc drawScaled*(target: pixie.Image, src: pixie.Image, sx, sy, sw, sh, dx, dy, dw, dh: float, opacity: float = 1.0) =
  ## Draw src[sx,sy,sw,sh] scaled into target at (dx,dy,dw,dh).
  if src.isNil or dw <= 0 or dh <= 0 or sw <= 0 or sh <= 0: return
  let ix = max(0, int(sx)); let iy = max(0, int(sy))
  let iw = min(int(sw), src.width - ix); let ih = min(int(sh), src.height - iy)
  if iw <= 0 or ih <= 0: return
  var piece = src
  if ix != 0 or iy != 0 or iw != src.width or ih != src.height:
    piece = src.subImage(ix, iy, iw, ih)
  let m = translate(vec2(float32(dx), float32(dy))) * scale(vec2(float32(dw) / float32(iw), float32(dh) / float32(ih)))
  if opacity < 1.0:
    let tmp = newImage(piece.width, piece.height)
    tmp.draw(piece)
    tmp.applyOpacity(float32(opacity))
    piece = tmp
  target.draw(piece, m)
