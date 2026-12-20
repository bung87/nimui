## DOM implementation of ImageDisplay: same sizing logic as the pixie backend; the element is
## produced by component_impl from `buffer` (url + intrinsic size) and the sub-image rectangle.
import ../../../core/component_base
import ../../../core/image_display
import ../../image_data

method validateData*(self: ImageDisplay) =
  if not self.imageInfoVal.data.isNil:
    let d = self.imageInfoVal.data
    self.buffer = ImageBuffer(url: d.url, w: d.width, h: d.height)
    var w = float(self.imageInfoVal.width)
    var h = float(self.imageInfoVal.height)
    if self.isSubImage:
      w = self.sw; h = self.sh
    if self.imageWidthVal <= 0: self.imageWidthVal = w
    if self.imageHeightVal <= 0: self.imageHeightVal = h
    if self.isSubImage:
      self.imageWidthVal = w
      self.imageHeightVal = h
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
