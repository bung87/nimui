## Component graphics interface backed by Pixie software rasterization.

import ../backend/backend_select
when not rendererDom:
  import pixie
import ../backend/component_graphics_base
import ../core/component_base
import ../graphics/draw_command
import ../util/color
export component_graphics_base

type
  ComponentGraphics* = ref object of ComponentGraphicsBase
    when rendererDom:
      pixelBytes*: seq[byte]  ## raster set through setPixels (RGBA8, straight alpha)
      pixelW*, pixelH*: int
    else:
      pixels*: Image          ## raster set through setPixels (RGBA8, straight alpha)

type PixelBuffer* = ref object
  data*: seq[byte]   ## RGBA8; a typed array on the JS target

when defined(js):
  proc newPixelBuffer*(n: int): PixelBuffer {.importjs: "({data: new Uint8ClampedArray(#)})".}
    ## RGBA pixel buffer for setPixels. On the JS target `data` is a typed array held in a wrapper object: assigning a
    ## seq to a field deep-copies it (turning it back into a plain Array), the wrapper keeps the typed array intact,
    ## so writes are cheap and setPixels copies it with a memcpy.
else:
  proc newPixelBuffer*(n: int): PixelBuffer = PixelBuffer(data: newSeq[byte](n))

when rendererDom:
  proc assignPixelBytes(g: ComponentGraphics, b: openArray[byte]) {.importjs: "(function(g, b){ var p = g.pixelBytes; if (p && p.length === b.length && p.constructor === Uint8ClampedArray) p.set(b); else g.pixelBytes = new Uint8ClampedArray(b); })(#, #)".}
    ## reuses the previous buffer when the size is unchanged: allocating a fresh ArrayBuffer per frame made the GC the bottleneck
    ## typed-array copy (fast; a plain `@bytes` is a per-element deep copy on the JS target and `ImageData.set` is then a memcpy)

  proc setPixels*(self: ComponentGraphics, bytes: openArray[byte], width, height: int) =
    inc self.revision
    if width <= 0 or height <= 0 or bytes.len < width * height * 4:
      self.pixelBytes = @[]; self.pixelW = 0; self.pixelH = 0
      return
    assignPixelBytes(self, bytes)
    self.pixelW = width; self.pixelH = height
    self.drawCommands.setLen(0)

  proc clearPixels*(self: ComponentGraphics) =
    inc self.revision
    self.pixelBytes = @[]; self.pixelW = 0; self.pixelH = 0
    self.drawCommands.setLen(0)
else:
  proc setPixels*(self: ComponentGraphics, bytes: openArray[byte], width, height: int) =
    inc self.revision
    ## Haxe ComponentGraphics.setPixels: replace the canvas content with a raw RGBA8 buffer
    if width <= 0 or height <= 0 or bytes.len < width * height * 4:
      self.pixels = nil
      return
    let img = newImage(width, height)
    for i in 0 ..< width * height:
      let a = bytes[i * 4 + 3]
      img.data[i] = rgbx(uint8(uint16(bytes[i * 4]) * a div 255), uint8(uint16(bytes[i * 4 + 1]) * a div 255),
                         uint8(uint16(bytes[i * 4 + 2]) * a div 255), a)
    self.pixels = img
    self.drawCommands.setLen(0)

  proc clearPixels*(self: ComponentGraphics) =
    inc self.revision
    self.pixels = nil
    self.drawCommands.setLen(0)

proc newComponentGraphics*(component: Component): ComponentGraphics =
  result = ComponentGraphics()
  result.initComponentGraphicsBase(component)

when not rendererDom:
  proc renderToPixieImage*(self: ComponentGraphics, targetImage: Image) =
    ## Replays cached draw commands into a Pixie surface.
    var ctx = newContext(targetImage)
    for cmd in self.drawCommands:
      case cmd.kind
      of cmdClear:
        targetImage.fill(rgba(0, 0, 0, 0))
      of cmdSetPixel:
        let c = cmd.pixelColor
        if int(cmd.pixelX) < targetImage.width and int(cmd.pixelY) < targetImage.height:
          targetImage[int(cmd.pixelX), int(cmd.pixelY)] = rgbx(uint8(c.r), uint8(c.g), uint8(c.b), uint8(c.a))
      of cmdSetPixels:
        discard
      of cmdMoveTo:
        ctx.moveTo(cmd.moveX, cmd.moveY)
      of cmdLineTo:
        ctx.lineTo(cmd.lineX, cmd.lineY)
      of cmdStrokeStyle:
        ctx.strokeStyle = color(float32(cmd.strokeColor.r)/255.0, float32(cmd.strokeColor.g)/255.0, float32(cmd.strokeColor.b)/255.0, float32(cmd.strokeAlpha))
        ctx.lineWidth = cmd.strokeThickness
      of cmdFillStyle:
        ctx.fillStyle = color(float32(cmd.fillColor.r)/255.0, float32(cmd.fillColor.g)/255.0, float32(cmd.fillColor.b)/255.0, float32(cmd.fillAlpha))
      of cmdCircle:
        ctx.circle(cmd.circleX, cmd.circleY, cmd.circleRadius)
      of cmdRectangle:
        ctx.rect(cmd.rectX, cmd.rectY, cmd.rectWidth, cmd.rectHeight)
      of cmdCurveTo:
        ctx.bezierCurveTo(cmd.controlX, cmd.controlY, cmd.controlX, cmd.controlY, cmd.anchorX, cmd.anchorY)
      of cmdCubicCurveTo:
        ctx.bezierCurveTo(cmd.controlX1, cmd.controlY1, cmd.controlX2, cmd.controlY2, cmd.cubicAnchorX, cmd.cubicAnchorY)
      of cmdBeginPath:
        ctx.beginPath()
      of cmdClosePath:
        ctx.closePath()
      of cmdImage:
        discard
