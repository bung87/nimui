## Intermediate vector and raster draw operations queued into component display lists.

import ../util/color
import ../util/variant

type
  DrawCommandKind* = enum
    cmdClear
    cmdSetPixel
    cmdSetPixels
    cmdMoveTo
    cmdLineTo
    cmdStrokeStyle
    cmdCircle
    cmdFillStyle
    cmdCurveTo
    cmdCubicCurveTo
    cmdRectangle
    cmdImage
    cmdBeginPath
    cmdClosePath

  DrawCommand* = object
    case kind*: DrawCommandKind
    of cmdClear, cmdBeginPath, cmdClosePath: discard
    of cmdSetPixel:
      pixelX*, pixelY*: float
      pixelColor*: Color
    of cmdSetPixels:
      pixels*: seq[byte]
    of cmdMoveTo:
      moveX*, moveY*: float
    of cmdLineTo:
      lineX*, lineY*: float
    of cmdStrokeStyle:
      strokeColor*: Color
      strokeThickness*: float
      strokeAlpha*: float
    of cmdCircle:
      circleX*, circleY*, circleRadius*: float
    of cmdFillStyle:
      fillColor*: Color
      fillAlpha*: float
    of cmdCurveTo:
      controlX*, controlY*, anchorX*, anchorY*: float
    of cmdCubicCurveTo:
      controlX1*, controlY1*, controlX2*, controlY2*, cubicAnchorX*, cubicAnchorY*: float
    of cmdRectangle:
      rectX*, rectY*, rectWidth*, rectHeight*: float
    of cmdImage:
      imageResource*: Variant
      imgX*, imgY*, imgWidth*, imgHeight*: float

# Factory procedures.
# On the JS target `DrawCommand(kind: ..., ...)` builds the literal and then deep-copies it (nimCopy over ~50 flat
# variant fields) which dominated animated canvases; the factories therefore fill `result` in place there.
when defined(js):
  template initCmd(k: DrawCommandKind, body: untyped) =
    {.cast(uncheckedAssign).}:
      result.kind = k
      body
else:
  template initCmd(k: DrawCommandKind, body: untyped) =
    result = DrawCommand(kind: k)
    {.cast(uncheckedAssign).}:
      body

when defined(js):
  let clearSingleton = block:
    var c: DrawCommand
    {.cast(uncheckedAssign).}: c.kind = cmdClear
    c
  proc drawClear*(): DrawCommand =
    {.emit: "`result` = `clearSingleton`;".}   # raw reference, no nimCopy; argument-less commands are never mutated: share one (a command literal is ~50 fields)
else:
  proc drawClear*(): DrawCommand {.inline.} = initCmd(cmdClear): discard
proc drawBeginPath*(): DrawCommand {.inline.} = initCmd(cmdBeginPath): discard
proc drawClosePath*(): DrawCommand {.inline.} = initCmd(cmdClosePath): discard

proc drawSetPixel*(x, y: float, col: Color): DrawCommand {.inline.} =
  initCmd(cmdSetPixel):
    result.pixelX = x; result.pixelY = y; result.pixelColor = col

proc drawMoveTo*(x, y: float): DrawCommand {.inline.} =
  initCmd(cmdMoveTo):
    result.moveX = x; result.moveY = y

proc drawLineTo*(x, y: float): DrawCommand {.inline.} =
  initCmd(cmdLineTo):
    result.lineX = x; result.lineY = y

proc drawCircle*(x, y, radius: float): DrawCommand {.inline.} =
  initCmd(cmdCircle):
    result.circleX = x; result.circleY = y; result.circleRadius = radius

proc drawRectangle*(x, y, w, h: float): DrawCommand {.inline.} =
  initCmd(cmdRectangle):
    result.rectX = x; result.rectY = y; result.rectWidth = w; result.rectHeight = h

proc drawFillStyle*(col: Color, alpha: float = 1.0): DrawCommand {.inline.} =
  initCmd(cmdFillStyle):
    result.fillColor = col; result.fillAlpha = alpha

proc drawStrokeStyle*(col: Color, thickness: float = 1.0, alpha: float = 1.0): DrawCommand {.inline.} =
  initCmd(cmdStrokeStyle):
    result.strokeColor = col; result.strokeThickness = thickness; result.strokeAlpha = alpha

proc drawImage*(res: Variant, x, y, w, h: float): DrawCommand {.inline.} =
  initCmd(cmdImage):
    result.imageResource = res; result.imgX = x; result.imgY = y; result.imgWidth = w; result.imgHeight = h
