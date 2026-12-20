## Image display (Image widget, icons, background images): state + invalidation pipeline
## (port of haxe.ui.backend.ImageBase + haxe.ui.core.ImageDisplay). Drawing: backend/image_display_impl.
import ../styles/composite_style_sheet
import ../core/component_base
import ../assets/image_info
import ../geom/rectangle
import ../validation/invalidation_flags
export image_info

method validateData*(self: ImageBase) {.base.} = discard
method validatePosition*(self: ImageBase) {.base.} = discard
method validateDisplay*(self: ImageBase) {.base.} = discard

proc newImageBase*(): ImageBase = ImageBase(depth: -1, aspectRatio: 1.0)
proc newImageDisplay*(): ImageDisplay = ImageDisplay(depth: -1, aspectRatio: 1.0)

proc isComponentInvalid*(self: ImageBase, flag: InvalidationFlag = InvalidationFlag.All): bool =
  if self.isAllInvalid: return true
  if flag == InvalidationFlag.All: return self.invFlags != {}
  flag in self.invFlags

proc invalidateComponent*(self: ImageBase, flag: InvalidationFlag = InvalidationFlag.All) =
  if self.parentComponent.isNil: return
  if flag == InvalidationFlag.All:
    self.isAllInvalid = true
    self.parentComponent.invalidateComponent(InvalidationFlag.ImageDisplay)
  elif flag notin self.invFlags:
    self.invFlags.incl flag
    self.parentComponent.invalidateComponent(InvalidationFlag.ImageDisplay)

proc validateComponent*(self: ImageBase) =
  if self.isValidating or not self.isComponentInvalid(): return
  self.isValidating = true
  let dataInvalid = self.isComponentInvalid(InvalidationFlag.Data)
  let positionInvalid = self.isComponentInvalid(InvalidationFlag.Position)
  let displayInvalid = self.isComponentInvalid(InvalidationFlag.Display)
  if dataInvalid: self.validateData()
  if positionInvalid: self.validatePosition()
  if displayInvalid: self.validateDisplay()
  self.invFlags = {}
  self.isAllInvalid = false
  self.isValidating = false

method dispose*(self: ImageBase) {.base.} =
  self.parentComponent = nil

proc left*(self: ImageBase): float {.inline.} = self.leftVal
proc `left=`*(self: ImageBase, v: float) =
  if v == self.leftVal: return
  self.leftVal = v
  self.invalidateComponent(InvalidationFlag.Position)
proc top*(self: ImageBase): float {.inline.} = self.topVal
proc `top=`*(self: ImageBase, v: float) =
  if v == self.topVal: return
  self.topVal = v
  self.invalidateComponent(InvalidationFlag.Position)
proc imageWidth*(self: ImageBase): float {.inline.} = self.imageWidthVal
proc `imageWidth=`*(self: ImageBase, v: float) =
  if self.imageWidthVal == v or v <= 0: return
  self.imageWidthVal = v
  self.invalidateComponent(InvalidationFlag.Display)
proc imageHeight*(self: ImageBase): float {.inline.} = self.imageHeightVal
proc `imageHeight=`*(self: ImageBase, v: float) =
  if self.imageHeightVal == v or v <= 0: return
  self.imageHeightVal = v
  self.invalidateComponent(InvalidationFlag.Display)
proc imageInfo*(self: ImageBase): ImageInfo {.inline.} = self.imageInfoVal
proc `imageInfo=`*(self: ImageBase, v: ImageInfo) =
  self.imageInfoVal = v
  self.imageWidthVal = float(v.width) * styleScale      # natural size follows the UI scale (HiDPI)
  self.imageHeightVal = float(v.height) * styleScale
  self.invalidateComponent(InvalidationFlag.Data)
  self.invalidateComponent(InvalidationFlag.Display)
proc `imageClipRect=`*(self: ImageBase, v: Rectangle) =
  self.imageClipRect = v
  self.invalidateComponent(InvalidationFlag.Display)
