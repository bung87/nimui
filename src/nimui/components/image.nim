## Image component displaying raster textures, vector resources, and data URIs.

import ../styles/composite_style_sheet   # styleScale: natural image size follows the UI scale
import std/[options, math]
import ../constants/horizontal_align
import ../constants/vertical_align
import ../constants/scale_mode
import ../geom/size as geomSize
import ../geom/rectangle
import ../util/variant
import ../core/component
export component
import ../core/composite_builder
import ../core/image_display
import ../layouts/default_layout
import ../styles/style
import ../behaviours/behaviour
import ../behaviours/data_behaviour
import ../behaviours/default_behaviour
import ../loaders/image/image_loaders
import ../events/ui_event
import ./canvas
import ../util/guid
import std/tables
export default_layout
export data_behaviour

type
  Image* = ref object of Component
    scaleMode*: ScaleMode
    resourceStyleValue*: string
    imageHorizontalAlign*: HorizontalAlign
    imageVerticalAlign*: VerticalAlign
    originalWidth*: float
    originalHeight*: float
    imageScale*: float

  ImageLayout* = ref object of DefaultLayout
  ImageBuilder* = ref object of CompositeBuilder

proc newImage*(resource: Variant = newVariant()): Image

# Layout implementation
# --- forward declarations (auto) ---
method resizeChildren*(self: ImageLayout)
method repositionChildren*(self: ImageLayout)
method calcAutoSize*(self: ImageLayout, exclusions: seq[Component] = @[]): Size
proc resource*(self: Image): Variant
proc `resource=`*(self: Image, value: Variant)
proc newImageLayout*(): ImageLayout =
  ImageLayout()

method resizeChildren*(self: ImageLayout) =
  if self.component.isNil: return
  let img = Image(self.component)
  if not img.hasImageDisplay(): return     # Haxe: `if (component.hasImageDisplay())` - getImageDisplay() would re-create a display that was just removed
  let disp = img.getImageDisplay()
  if disp.isNil or img.originalWidth <= 0 or img.originalHeight <= 0: return

  let uSize = self.usableSize()
  let maxWidth = if img.autoWidth: -1.0 else: uSize.width
  let maxHeight = if img.autoHeight: -1.0 else: uSize.height

  var scaleW = if maxWidth != -1.0: maxWidth / img.originalWidth else: 1.0
  var scaleH = if maxHeight != -1.0: maxHeight / img.originalHeight else: 1.0

  scaleW *= img.imageScale
  scaleH *= img.imageScale

  if img.scaleMode != ScaleMode.Fill:
    var finalScale = 1.0
    case img.scaleMode
    of ScaleMode.FitInside: finalScale = min(scaleW, scaleH)
    of ScaleMode.FitOutside: finalScale = max(scaleW, scaleH)
    of ScaleMode.FitWidth: finalScale = scaleW
    of ScaleMode.FitHeight: finalScale = scaleH
    else: finalScale = 1.0

    disp.imageWidth = img.originalWidth * finalScale
    disp.imageHeight = img.originalHeight * finalScale
  else:
    disp.imageWidth = img.originalWidth * scaleW
    disp.imageHeight = img.originalHeight * scaleH

method repositionChildren*(self: ImageLayout) =
  if self.component.isNil: return
  let img = Image(self.component)
  if not img.hasImageDisplay(): return
  let disp = img.getImageDisplay()
  if disp.isNil: return

  var xpos = 0.0
  var ypos = 0.0

  case img.imageHorizontalAlign
  of HorizontalAlign.Center:
    xpos = (img.width() - disp.imageWidth) / 2.0
  of HorizontalAlign.Right:
    xpos = img.width() - disp.imageWidth - self.paddingRight()
  else:
    xpos = self.paddingLeft()

  case img.imageVerticalAlign
  of VerticalAlign.Center:
    ypos = (img.height() - disp.imageHeight) / 2.0
  of VerticalAlign.Bottom:
    ypos = img.height() - disp.imageHeight - self.paddingBottom()
  else:
    ypos = self.paddingTop()

  disp.left = xpos
  disp.top = ypos

method calcAutoSize*(self: ImageLayout, exclusions: seq[Component] = @[]): Size =
  let size = procCall self.DefaultLayout.calcAutoSize(exclusions)
  if not self.component.isNil and self.component.hasImageDisplay():
    let disp = self.component.getImageDisplay()
    if not disp.isNil:
      size.width += disp.imageWidth
      size.height += disp.imageHeight
  size

method applyStyle*(self: Image, style: Style) =
  procCall self.Component.applyStyle(style)
  if style.isNil: return
  if style.resource.isSome and self.resourceStyleValue != style.resource.get():
    self.resourceStyleValue = style.resource.get()
    self.resource = toVariant(style.resource.get())

# Behaviours
type
  ImageResourceBehaviour* = ref object of DataBehaviour
    canvasMap: Table[string, Canvas]   # canvases used as images are cloned once and cached by id

proc applyImageInfo*(img: Image, info: ImageInfo) =
  ## shows already decoded image data (Haxe: `image.resource = imageInfo.data`)
  if info.data.isNil: return
  let disp = img.getImageDisplay()
  disp.imageInfo = info
  img.originalWidth = float(info.width) * styleScale
  img.originalHeight = float(info.height) * styleScale
  discard img.autoSize()
  img.invalidateComponentLayout()
  img.dispatch(newUIEvent(EventChange))

method validateData*(self: ImageResourceBehaviour) =
  let img = Image(self.component)
  if self.value.isNull or (not self.value.isComponent and self.value.toString().len == 0):
    # resource cleared: drop the image (e.g. the check mark when :selected is removed)
    img.removeImageDisplay()
    img.originalWidth = 0.0
    img.originalHeight = 0.0
    img.invalidateComponentLayout()
    return

  if self.value.isComponent and self.value.toComponent() of Canvas:
    # canvases can be used as icons / images (Haxe ResourceBehaviour)
    let canvas = Canvas(self.value.toComponent())
    if canvas.id.len == 0: canvas.id = uuid()
    let existing = findComponent[Canvas](img, "", false)
    if not existing.isNil and existing.id == canvas.id: return
    if not existing.isNil: discard img.removeComponent(existing, false)
    var shown: Canvas
    if self.canvasMap.hasKey(canvas.id): shown = self.canvasMap[canvas.id]
    else:
      shown = cloneCanvas(canvas)
      shown.id = canvas.id
      self.canvasMap[canvas.id] = shown
    discard img.addComponent(shown)
    return
  if self.value.isComponent and self.value.toComponent() of Image:
    discard img.addComponent(self.value.toComponent())
    return

  image_loaders.instance().load(self.value, proc(info: ImageInfo) =
    img.applyImageInfo(info)
  )

proc newImage*(resource: Variant = newVariant()): Image =
  result = Image(
    scaleMode: ScaleMode.Fill,
    imageHorizontalAlign: HorizontalAlign.Center,
    imageVerticalAlign: VerticalAlign.Center,
    originalWidth: 0.0,
    originalHeight: 0.0,
    imageScale: 1.0
  )
  result.layoutFactory = proc(): Layout = newImageLayout()
  result.initComponent("Image")
  result.addTypeClasses("Image")
  discard result.createImageDisplay()

  result.behaviours.register("resource", proc(c: ComponentRoot): Behaviour =
    let b = ImageResourceBehaviour()
    b.initBehaviour(c)
    b
  )

  if not resource.isNull:
    result.behaviours.set("resource", resource)

proc resource*(self: Image): Variant =
  self.behaviours.get("resource")

proc `resource=`*(self: Image, value: Variant) =
  self.behaviours.set("resource", value)
