## Canvas drawing for the DOM backend: replays the recorded draw commands onto a <canvas> with the
## 2D context (same semantics as the pixie renderer: immediate stroke on lineTo, fill+stroke for
## circles/rectangles, 1px setPixel).
import std/[options, math]
import std/dom
import ../../../graphics/component_graphics
import ../../../graphics/draw_command
import ../../../util/color as ucolor
import ../../../util/variant
import ../../../util/render_state
import ../../image_cache
import ../../image_data
import ../../web/dom_util

proc rgbaStr(c: ucolor.Color, a: float): cstring =
  cstring("rgba(" & $int(c.r) & "," & $int(c.g) & "," & $int(c.b) & "," & $a & ")")

proc cachedImage(url: string): Element {.importjs: "(function(u){var c=(window.__nimuiImgs||(window.__nimuiImgs={}));var i=c[u];if(!i){i=new Image();i.onload=function(){if(window.__nimuiDirty)window.__nimuiDirty();};i.src=u;c[u]=i;}return i;})(#)".}
proc imageReady(i: Element): bool {.importjs: "(function(i){ return i.complete && i.naturalWidth > 0; })(#)".}

proc putPixels(ctx: CanvasCtx, g: ComponentGraphics, pw, ph, w, h: int) =
  let bytes = g.pixelBytes   # (a seq passed by value is deep-copied on the JS target; read it through the ref instead)
  ## raw RGBA layer, drawn through a scratch canvas so it follows the device-pixel transform.
  ## The scratch canvas + ImageData are cached per size (re-creating them every frame dominated
  ## animated pixel canvases) and filled with one typed-array `set`.
  {.emit: """
  var sc = window.__nimuiPx || (window.__nimuiPx = {});
  if (!sc.tmp || sc.w !== `pw` || sc.h !== `ph`) {
    sc.tmp = document.createElement('canvas'); sc.tmp.width = `pw`; sc.tmp.height = `ph`;
    sc.tctx = sc.tmp.getContext('2d'); sc.id = sc.tctx.createImageData(`pw`, `ph`); sc.w = `pw`; sc.h = `ph`;
  }
  sc.id.data.set(`bytes`.length === `pw` * `ph` * 4 ? `bytes` : `bytes`.slice(0, `pw` * `ph` * 4));
  sc.tctx.putImageData(sc.id, 0, 0);
  `ctx`.drawImage(sc.tmp, 0, 0, `pw`, `ph`);
  """.}

proc setupCanvas(canvas: Element, w, h: int) =
  ## backing store at device resolution, CSS size in logical pixels, context scaled to logical units
  {.emit: """
  var dpr = window.devicePixelRatio || 1;
  var bw = Math.round(`w` * dpr), bh = Math.round(`h` * dpr);
  if (`canvas`.width !== bw || `canvas`.height !== bh) { `canvas`.width = bw; `canvas`.height = bh; }
  `canvas`.style.width = `w` + 'px'; `canvas`.style.height = `h` + 'px';
  var c = `canvas`.getContext('2d'); c.setTransform(dpr, 0, 0, dpr, 0, 0);
  """.}

proc setFill(ctx: CanvasCtx, s: cstring) {.importjs: "#.fillStyle = #".}
proc setStroke(ctx: CanvasCtx, s: cstring) {.importjs: "#.strokeStyle = #".}
proc setLineWidth(ctx: CanvasCtx, w: float) {.importjs: "#.lineWidth = #".}
proc beginP(ctx: CanvasCtx) {.importjs: "#.beginPath()".}
proc moveToJs(ctx: CanvasCtx, x, y: float) {.importjs: "#.moveTo(#, #)".}
proc lineToJs(ctx: CanvasCtx, x, y: float) {.importjs: "#.lineTo(#, #)".}
proc strokeJs(ctx: CanvasCtx) {.importjs: "#.stroke()".}
proc fillJs(ctx: CanvasCtx) {.importjs: "#.fill()".}
proc arcJs(ctx: CanvasCtx, x, y, r: float) {.importjs: "#.arc(#, #, #, 0, Math.PI * 2)".}
proc rectJs(ctx: CanvasCtx, x, y, w, h: float) {.importjs: "#.rect(#, #, #, #)".}
proc fillRectJs(ctx: CanvasCtx, x, y, w, h: float) {.importjs: "#.fillRect(#, #, #, #)".}
proc quadJs(ctx: CanvasCtx, cx, cy, x, y: float) {.importjs: "#.quadraticCurveTo(#, #, #, #)".}
proc cubicJs(ctx: CanvasCtx, c1x, c1y, c2x, c2y, x, y: float) {.importjs: "#.bezierCurveTo(#, #, #, #, #, #)".}
proc clearJs(ctx: CanvasCtx, w, h: float) {.importjs: "#.clearRect(0, 0, #, #)".}
proc drawImg(ctx: CanvasCtx, im: Element, x, y, w, h: float) {.importjs: "#.drawImage(#, #, #, #, #)".}

proc renderGraphicsDom*(self: ComponentGraphics, canvas: Element, w, h: int) =
  ## full repaint of `canvas` from the recorded commands (and the raw pixel layer, if any)
  setupCanvas(canvas, max(1, w), max(1, h))
  let ctx = canvas.ctx2d()
  clearJs(ctx, float(w), float(h))
  if self.pixelBytes.len > 0: putPixels(ctx, self, self.pixelW, self.pixelH, w, h)
  var cur = (x: 0.0, y: 0.0)
  var strokeColor = none(ucolor.Color)
  var strokeThick = 1.0
  var strokeAlpha = 1.0
  var fillColor = none(ucolor.Color)
  var fillAlpha = 1.0
  for ci in 0 ..< self.drawCommands.len:
    template cmd: untyped = self.drawCommands[ci]   # no per-command copy (value objects are deep-copied on the JS target)
    case cmd.kind
    of cmdClear: clearJs(ctx, float(w), float(h))
    of cmdMoveTo: cur = (cmd.moveX, cmd.moveY)
    of cmdLineTo:
      if strokeColor.isSome:
        ctx.setStroke(rgbaStr(strokeColor.get(), strokeAlpha)); ctx.setLineWidth(max(strokeThick, 1.0))
        ctx.beginP(); ctx.moveToJs(cur.x, cur.y); ctx.lineToJs(cmd.lineX, cmd.lineY); ctx.strokeJs()
      cur = (cmd.lineX, cmd.lineY)
    of cmdStrokeStyle:
      strokeThick = cmd.strokeThickness
      strokeColor = some(cmd.strokeColor)
      strokeAlpha = cmd.strokeAlpha
    of cmdFillStyle:
      fillColor = some(cmd.fillColor)
      fillAlpha = cmd.fillAlpha
    of cmdCircle:
      let r = cmd.circleRadius + strokeThick
      if fillColor.isSome:
        ctx.setFill(rgbaStr(fillColor.get(), fillAlpha)); ctx.beginP(); ctx.arcJs(cmd.circleX, cmd.circleY, r); ctx.fillJs()
      if strokeColor.isSome:
        ctx.setStroke(rgbaStr(strokeColor.get(), strokeAlpha)); ctx.setLineWidth(strokeThick)
        ctx.beginP(); ctx.arcJs(cmd.circleX, cmd.circleY, r); ctx.strokeJs()
    of cmdCurveTo:
      if strokeColor.isSome:
        ctx.setStroke(rgbaStr(strokeColor.get(), strokeAlpha)); ctx.setLineWidth(max(strokeThick, 1.0))
        ctx.beginP(); ctx.moveToJs(cur.x, cur.y); ctx.quadJs(cmd.controlX, cmd.controlY, cmd.anchorX, cmd.anchorY); ctx.strokeJs()
      cur = (cmd.anchorX, cmd.anchorY)
    of cmdCubicCurveTo:
      if strokeColor.isSome:
        ctx.setStroke(rgbaStr(strokeColor.get(), strokeAlpha)); ctx.setLineWidth(max(strokeThick, 1.0))
        ctx.beginP(); ctx.moveToJs(cur.x, cur.y)
        ctx.cubicJs(cmd.controlX1, cmd.controlY1, cmd.controlX2, cmd.controlY2, cmd.cubicAnchorX, cmd.cubicAnchorY); ctx.strokeJs()
      cur = (cmd.cubicAnchorX, cmd.cubicAnchorY)
    of cmdRectangle:
      if fillColor.isSome:
        ctx.setFill(rgbaStr(fillColor.get(), fillAlpha)); ctx.fillRectJs(cmd.rectX, cmd.rectY, cmd.rectWidth, cmd.rectHeight)
      if strokeColor.isSome:
        ctx.setStroke(rgbaStr(strokeColor.get(), strokeAlpha)); ctx.setLineWidth(strokeThick)
        ctx.beginP(); ctx.rectJs(cmd.rectX, cmd.rectY, cmd.rectWidth, cmd.rectHeight); ctx.strokeJs()
    of cmdSetPixel:
      ctx.setFill(rgbaStr(cmd.pixelColor, 1.0)); ctx.fillRectJs(cmd.pixelX, cmd.pixelY, 1, 1)
    of cmdImage:
      var data: ImageData = nil
      if cmd.imageResource.kind == vkImageData: data = cmd.imageResource.imgVal
      elif cmd.imageResource.kind == vkString: data = getImage(cmd.imageResource.toString()).data
      if not data.isNil:
        let im = cachedImage(data.url)
        if imageReady(im):
          let iw = if cmd.imgWidth > 0: cmd.imgWidth else: float(data.width)
          let ih = if cmd.imgHeight > 0: cmd.imgHeight else: float(data.height)
          ctx.drawImg(im, cmd.imgX, cmd.imgY, iw, ih)
    else: discard
