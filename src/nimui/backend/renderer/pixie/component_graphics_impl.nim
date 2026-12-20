## Canvas drawing: port of kha ComponentGraphicsImpl.renderTo (immediate stroke on lineTo,
## fill + stroke for circles/rects, 20-segment Béziers, 1px setPixel) on Pixie.

import std/[options, math]
import pixie
import ../../../core/component
import ../../../components/canvas
import ../../../graphics/component_graphics
import ../../../graphics/draw_command
import ../../../util/color as ucolor
import ../../../util/variant
import ../../image_data
import ./component_impl
import ./pixie_styler
import ../../image_cache
import ./image_display_impl

const bezierSegments = 20

proc rgbaOf(c: ucolor.Color, alpha: int): pixie.Color =
  color(float32(c.r) / 255, float32(c.g) / 255, float32(c.b) / 255, float32(alpha) / 255)

proc strokeLine(g: pixie.Image, x1, y1, x2, y2, thick: float, col: pixie.Color) =
  let p = newPath()
  p.moveTo(float32(x1), float32(y1))
  p.lineTo(float32(x2), float32(y2))
  let paint = newPaint(SolidPaint)
  paint.color = col
  g.strokePath(p, paint, strokeWidth = float32(max(thick, 1.0)), lineCap = ButtCap)

proc renderGraphics*(self: ComponentGraphics, g: pixie.Image, ox, oy: float) =
  let c = self.component
  if c.isNil: return
  let (sx0, sy0) = c.screenXY()
  let sx = sx0 - ox
  let sy = sy0 - oy
  if not self.pixels.isNil:
    g.draw(self.pixels, translate(vec2(float32(sx), float32(sy))))
  var cur = (x: 0.0, y: 0.0)
  var strokeColor = none(ucolor.Color)
  var strokeThick = 1.0
  var strokeAlpha = 255
  var fillColor = none(ucolor.Color)
  var fillAlpha = 255

  for cmd in self.drawCommands:
    case cmd.kind
    of cmdClear:
      blendRect(g, int(sx), int(sy), int(c.width()), int(c.height()), 0xFFFFFF, 1.0)
    of cmdMoveTo:
      cur = (cmd.moveX, cmd.moveY)
    of cmdLineTo:
      if strokeColor.isSome:
        strokeLine(g, sx + cur.x, sy + cur.y, sx + cmd.lineX, sy + cmd.lineY, strokeThick, rgbaOf(strokeColor.get(), strokeAlpha))
      cur = (cmd.lineX, cmd.lineY)
    of cmdStrokeStyle:
      strokeThick = cmd.strokeThickness
      strokeColor = some(cmd.strokeColor)
      strokeAlpha = int(cmd.strokeAlpha * 255)
    of cmdFillStyle:
      fillColor = some(cmd.fillColor)
      fillAlpha = int(cmd.fillAlpha * 255)
    of cmdCircle:
      let r = cmd.circleRadius + strokeThick
      if fillColor.isSome:
        let p = newPath(); p.circle(float32(sx + cmd.circleX), float32(sy + cmd.circleY), float32(r))
        let paint = newPaint(SolidPaint); paint.color = rgbaOf(fillColor.get(), fillAlpha)
        g.fillPath(p, paint)
      if strokeColor.isSome:
        let p = newPath(); p.circle(float32(sx + cmd.circleX), float32(sy + cmd.circleY), float32(r))
        let paint = newPaint(SolidPaint); paint.color = rgbaOf(strokeColor.get(), strokeAlpha)
        g.strokePath(p, paint, strokeWidth = float32(strokeThick))
    of cmdCurveTo:
      if strokeColor.isSome:
        let x0 = sx + cur.x; let y0 = sy + cur.y
        var px = x0; var py = y0
        for i in 1 .. bezierSegments:
          let t: float = float(i) / float(bezierSegments)
          let nx = (1.0 - t) * (1.0 - t) * x0 + 2.0 * (1.0 - t) * t * (sx + cmd.controlX) + t * t * (sx + cmd.anchorX)
          let ny = (1.0 - t) * (1.0 - t) * y0 + 2.0 * (1.0 - t) * t * (sy + cmd.controlY) + t * t * (sy + cmd.anchorY)
          strokeLine(g, px, py, nx, ny, strokeThick, rgbaOf(strokeColor.get(), strokeAlpha))
          px = nx; py = ny
      cur = (cmd.anchorX, cmd.anchorY)
    of cmdCubicCurveTo:
      if strokeColor.isSome:
        let x0 = sx + cur.x; let y0 = sy + cur.y
        var px = x0; var py = y0
        for i in 1 .. bezierSegments:
          let t: float = float(i) / float(bezierSegments)
          let u: float = 1.0 - t
          let nx = u*u*u*x0 + 3.0*u*u*t*(sx + cmd.controlX1) + 3.0*u*t*t*(sx + cmd.controlX2) + t*t*t*(sx + cmd.cubicAnchorX)
          let ny = u*u*u*y0 + 3.0*u*u*t*(sy + cmd.controlY1) + 3.0*u*t*t*(sy + cmd.controlY2) + t*t*t*(sy + cmd.cubicAnchorY)
          strokeLine(g, px, py, nx, ny, strokeThick, rgbaOf(strokeColor.get(), strokeAlpha))
          px = nx; py = ny
      cur = (cmd.cubicAnchorX, cmd.cubicAnchorY)
    of cmdRectangle:
      if fillColor.isSome:
        blendRect(g, int(sx + cmd.rectX), int(sy + cmd.rectY), int(cmd.rectWidth), int(cmd.rectHeight),
                  (int(fillColor.get().r) shl 16) or (int(fillColor.get().g) shl 8) or int(fillColor.get().b),
                  float(fillAlpha) / 255.0)
      if strokeColor.isSome:
        let p = newPath(); p.rect(float32(sx + cmd.rectX), float32(sy + cmd.rectY), float32(cmd.rectWidth), float32(cmd.rectHeight))
        let paint = newPaint(SolidPaint); paint.color = rgbaOf(strokeColor.get(), strokeAlpha)
        g.strokePath(p, paint, strokeWidth = float32(strokeThick))
    of cmdSetPixel:
      let col = cmd.pixelColor
      blendRect(g, int(sx + cmd.pixelX), int(sy + cmd.pixelY), 1, 1,
                (int(col.r) shl 16) or (int(col.g) shl 8) or int(col.b), 1.0)
    of cmdImage:
      var data: ImageData = nil
      if cmd.imageResource.kind == vkImageData: data = cmd.imageResource.imgVal
      elif cmd.imageResource.kind == vkString:
        let info = getImage(cmd.imageResource.toString())
        data = info.data
      if not data.isNil and not data.image.isNil:
        let iw = if cmd.imgWidth > 0: cmd.imgWidth else: float(data.width)
        let ih = if cmd.imgHeight > 0: cmd.imgHeight else: float(data.height)
        drawScaled(g, data.image, 0, 0, float(data.width), float(data.height), sx + cmd.imgX, sy + cmd.imgY, iw, ih, 1.0)
    else: discard

proc canvasTest(c: Component): bool = c of Canvas
proc canvasDraw(c: Component, target: pixie.Image, ox, oy: float) =
  let cv = Canvas(c)
  if not cv.graphics.isNil: cv.graphics.renderGraphics(target, ox, oy)

registerCustomRenderer(canvasTest, canvasDraw)
