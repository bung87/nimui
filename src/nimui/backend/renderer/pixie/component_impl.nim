## Render tree: port of kha ComponentImpl.renderTo (layered batching, clip scopes, opacity).
##
## Layers: all styles, then all images, then all text (as Kha's batching) unless a Window/Dialog
## is present in the tree (batch breaker), in which case drawing is strictly sequential.
## Clip scopes (scissor) are rendered into a transparent layer and composited back, which is
## equivalent to scissored source-over drawing.

import std/[options, math, tables]
import pixie
import ../../../filters/tint
import ../../../core/component
import ../../../geom/rectangle
import ../../../styles/style
import ./pixie_styler
import ../../text_base
import ./image_display_impl
import ./image_data

type
  OpKind = enum opScissor, opClear, opStyle, opImage, opText, opCustom
  RenderOp = object
    kind: OpKind
    comp: Component
    x, y, w, h: int

  CustomRenderer* = proc(c: Component, target: pixie.Image, ox, oy: float) {.closure.}

var customRenderers*: seq[tuple[test: proc(c: Component): bool {.closure.}, draw: CustomRenderer]]
proc registerCustomRenderer*(test: proc(c: Component): bool {.closure.}, draw: CustomRenderer) =
  customRenderers.add((test: test, draw: draw))

var batchBreakerTest*: proc(c: Component): bool {.closure.} = nil   # set by apps that have Window/Dialog classes
var noBatch*: bool = false

proc screenXY*(c: Component): (float, float) =
  ## Haxe ComponentImpl.screenX/Y: sum of lefts, minus clip-rect offsets of every ancestor-or-self.
  var xpos = 0.0
  var ypos = 0.0
  var cur = c
  while not cur.isNil:
    xpos += cur.left
    ypos += cur.top
    if not cur.componentClipRect.isNil:
      xpos -= cur.componentClipRect.left
      ypos -= cur.componentClipRect.top
    cur = cur.parentComponent
  (xpos, ypos)

proc calcOpacity*(c: Component): float =
  result = 1.0
  var cur = c
  while not cur.isNil:
    if not cur.style.isNil and cur.style.opacity.isSome: result *= cur.style.opacity.get()
    cur = cur.parentComponent

proc findRoot*(c: Component): Component =
  result = c
  while not result.parentComponent.isNil: result = result.parentComponent

proc hasBatchBreaker(root: Component): bool =
  if batchBreakerTest.isNil: return false
  var found = false
  proc walk(c: Component) =
    if found: return
    if batchBreakerTest(c): found = true; return
    for ch in c.childComponents: walk(ch)
  walk(root)
  found

proc isOffscreen(c: Component, screenW, screenH: float): bool =
  let (x, y) = c.screenXY()
  let r = newRectangle(x, y, c.width(), c.height())
  let screen = newRectangle(0, 0, screenW, screenH)
  not screen.intersects(r)

# ---------------------------------------------------------------- op execution
proc drawStyleOp(c: Component, t: pixie.Image, ox, oy: float) =
  let (x, y) = c.screenXY()
  paintStyle(t, c.style, x - ox, y - oy, c.width(), c.height(), c.calcOpacity())

proc tintedBuffer(d: ImageDisplay, color: int, amount: float): pixie.Image =
  ## `filter: tint(color, amount)`: blend the rgb of every pixel towards `color`, alpha is kept
  let key = $color & ":" & $amount
  if d.tintBuf != nil and d.tintSrc == d.buffer and d.tintKey == key: return d.tintBuf
  let src = d.buffer
  let res = newImage(src.width, src.height)
  let cr = float((color shr 16) and 0xff)
  let cg = float((color shr 8) and 0xff)
  let cb = float(color and 0xff)
  for i in 0 ..< src.data.len:
    let px = src.data[i]
    let a = float(px.a) / 255.0
    let r = float(px.r) * (1.0 - amount) + cr * a * amount
    let g = float(px.g) * (1.0 - amount) + cg * a * amount
    let b = float(px.b) * (1.0 - amount) + cb * a * amount
    res.data[i] = rgbx(uint8(clamp(r, 0, 255)), uint8(clamp(g, 0, 255)), uint8(clamp(b, 0, 255)), px.a)
  d.tintSrc = src; d.tintBuf = res; d.tintKey = key
  res

proc drawImageOp(c: Component, t: pixie.Image, ox, oy: float) =
  let d = c.imageDisplay
  if d.isNil or d.buffer.isNil: return
  var buf = d.buffer
  for f in c.style.filter:
    if f of Tint: buf = tintedBuffer(d, Tint(f).color, Tint(f).amount)
  let (x, y) = c.screenXY()
  let ix = float(int(x + d.left)) - ox
  let iy = float(int(y + d.top)) - oy
  let op = c.calcOpacity()
  if d.isSubImage:
    drawScaled(t, buf, d.sx, d.sy, d.sw, d.sh, ix, iy, d.imageWidth, d.imageHeight, op)
  elif d.scaled():
    drawScaled(t, buf, 0, 0, float(buf.width), float(buf.height), ix, iy, d.imageWidth, d.imageHeight, op)
  else:
    drawScaled(t, buf, 0, 0, float(buf.width), float(buf.height), ix, iy,
               float(buf.width), float(buf.height), op)

proc drawTextOp(c: Component, t: pixie.Image, ox, oy: float) =
  let (x, y) = c.screenXY()
  let op = c.calcOpacity()
  if not c.textDisplay.isNil: c.textDisplay.renderTo(t, x - ox, y - oy, op)
  if not c.textInput.isNil: c.textInput.renderTo(t, x - ox, y - oy, op)

# Clip scopes render into a transparent layer that is composited back. The layers of a frame have the same sizes as the
# layers of the previous frame, so they are pooled by size instead of being allocated (zero initialised) again.
var layerPool: Table[(int, int), seq[pixie.Image]]
var layerPoolBytes = 0
const maxLayerPoolBytes = 24 * 1024 * 1024

proc acquireLayer(w, h: int): pixie.Image =
  let key = (w, h)
  if layerPool.hasKey(key) and layerPool[key].len > 0:
    result = layerPool[key].pop()
    layerPoolBytes -= w * h * 4
    zeroMem(addr result.data[0], result.data.len * sizeof(ColorRGBX))   # fully transparent again
  else:
    result = newImage(w, h)

proc releaseLayer(img: pixie.Image) =
  let bytes = img.width * img.height * 4
  if layerPoolBytes + bytes > maxLayerPoolBytes:
    if bytes > maxLayerPoolBytes: return
    layerPool.clear()                    # sizes changed (resize / other screen): start over
    layerPoolBytes = 0
  layerPool.mgetOrPut((img.width, img.height), @[]).add img
  layerPoolBytes += bytes

proc execOp(op: RenderOp, t: pixie.Image, ox, oy: float) =
  case op.kind
  of opStyle: drawStyleOp(op.comp, t, ox, oy)
  of opImage: drawImageOp(op.comp, t, ox, oy)
  of opText: drawTextOp(op.comp, t, ox, oy)
  of opCustom:
    for r in customRenderers:
      if r.test(op.comp): r.draw(op.comp, t, ox, oy)
  else: discard

proc execList(ops: seq[RenderOp], i: var int, t: pixie.Image, ox, oy: float, stopAtClear: bool) =
  ## Executes ops starting at i; nested scissor scopes render into a transparent layer.
  while i < ops.len:
    let op = ops[i]
    case op.kind
    of opClear:
      if stopAtClear: return
      inc i
    of opScissor:
      inc i
      # clamp to target
      let x0 = max(op.x, int(ox)); let y0 = max(op.y, int(oy))
      let x1 = min(op.x + op.w, int(ox) + t.width); let y1 = min(op.y + op.h, int(oy) + t.height)
      if x1 <= x0 or y1 <= y0 or op.w <= 0 or op.h <= 0:
        # empty scope: skip to matching clear
        var depth = 1
        while i < ops.len and depth > 0:
          if ops[i].kind == opScissor: inc depth
          elif ops[i].kind == opClear: dec depth
          inc i
        continue
      let layer = acquireLayer(x1 - x0, y1 - y0)
      execList(ops, i, layer, float(x0), float(y0), true)
      if i < ops.len and ops[i].kind == opClear: inc i
      t.draw(layer, translate(vec2(float32(x0 - int(ox)), float32(y0 - int(oy)))))
      releaseLayer(layer)
    else:
      execOp(op, t, ox, oy)
      inc i

# ---------------------------------------------------------------- damage support
const paintMargin* = 12.0      ## style painting may overflow the box (drop shadows, hard shadow offset, outlines)

proc paintRect*(c: Component): tuple[x0, y0, x1, y1: float] =
  ## bounding box (screen coordinates) of everything the component's own ops can draw, margin included
  let (x, y) = c.screenXY()
  var x0 = x; var y0 = y; var x1 = x + c.width(); var y1 = y + c.height()
  let td = c.textDisplay
  if not td.isNil and td.textVal.len > 0:
    x0 = min(x0, x + td.leftVal); y0 = min(y0, y + td.topVal)
    x1 = max(x1, x + td.leftVal + max(td.widthVal, td.textWidthVal)); y1 = max(y1, y + td.topVal + td.textHeightVal)
  let im = c.imageDisplay
  if not im.isNil and not im.buffer.isNil:
    x0 = min(x0, x + im.leftVal); y0 = min(y0, y + im.topVal)
    x1 = max(x1, x + im.leftVal + im.imageWidthVal); y1 = max(y1, y + im.topVal + im.imageHeightVal)
  (x0 - paintMargin, y0 - paintMargin, x1 + paintMargin, y1 + paintMargin)

var cullOn = false                    ## region rendering: components that cannot touch the region get no ops
var cullX0, cullY0, cullX1, cullY1: float

proc touchesCull(x0, y0, x1, y1: float): bool =
  not cullOn or (x0 < cullX1 and x1 > cullX0 and y0 < cullY1 and y1 > cullY0)

# ---------------------------------------------------------------- tree walk
proc collect(c: Component, screenW, screenH: float, batch: bool,
             styles, images, texts: var seq[RenderOp]) =
  if not c.isReady or c.hidden: return
  if c.style.isNil: return
  if isOffscreen(c, screenW, screenH): return
  let (x, y) = c.screenXY()
  let clip = c.componentClipRect
  var scissor = RenderOp(kind: opClear)
  let hasClip = not clip.isNil
  if cullOn and hasClip and not touchesCull(x + clip.left, y + clip.top, x + clip.left + clip.width, y + clip.top + clip.height):
    return                                  # nothing inside this clip scope can reach the region
  let own = if cullOn: c.paintRect() else: (0.0, 0.0, 0.0, 0.0)
  let drawSelf = not cullOn or touchesCull(own.x0, own.y0, own.x1, own.y1)
  if hasClip:
    scissor = RenderOp(kind: opScissor, x: int(x + clip.left), y: int(y + clip.top),
                       w: int(ceil(clip.width)), h: int(ceil(clip.height)))
    styles.add scissor
    if batch: images.add scissor; texts.add scissor
  if drawSelf:
    styles.add RenderOp(kind: opStyle, comp: c)
    if not c.imageDisplay.isNil and not c.imageDisplay.buffer.isNil:
      if batch: images.add RenderOp(kind: opImage, comp: c)
      else: styles.add RenderOp(kind: opImage, comp: c)
    if not c.textDisplay.isNil or not c.textInput.isNil:
      if batch: texts.add RenderOp(kind: opText, comp: c)
      else: styles.add RenderOp(kind: opText, comp: c)
    styles.add RenderOp(kind: opCustom, comp: c)
  for ch in c.childComponents:
    collect(ch, screenW, screenH, batch, styles, images, texts)
  if hasClip:
    let clr = RenderOp(kind: opClear)
    styles.add clr
    if batch: images.add clr; texts.add clr

proc renderTo*(root: Component, target: pixie.Image) =
  ## Render a root component tree onto `target` (absolute coordinates).
  if root.isNil or not root.isReady or root.hidden: return
  let batch = (not noBatch) and (not hasBatchBreaker(root))
  var styles, images, texts: seq[RenderOp]
  collect(root, float(target.width), float(target.height), batch, styles, images, texts)
  for lst in [styles, images, texts]:
    var i = 0
    execList(lst, i, target, 0, 0, false)

proc renderRegion*(roots: seq[Component], layer: pixie.Image, x0, y0, x1, y1: int, screenW, screenH: float) =
  ## Render the roots into `layer` (already filled with the background) which stands for the screen rectangle
  ## [x0,x1) x [y0,y1): the same ops as renderTo, minus the ones that cannot touch the rectangle.
  cullOn = true
  cullX0 = float(x0); cullY0 = float(y0); cullX1 = float(x1); cullY1 = float(y1)
  try:
    for root in roots:
      if root.isNil or not root.isReady or root.hidden: continue
      let batch = (not noBatch) and (not hasBatchBreaker(root))
      var styles, images, texts: seq[RenderOp]
      collect(root, screenW, screenH, batch, styles, images, texts)
      for lst in [styles, images, texts]:
        var i = 0
        execList(lst, i, layer, float(x0), float(y0), false)
  finally:
    cullOn = false
