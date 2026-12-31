## Optional HarfNim-backed TrueType text measurement and outline rendering (`-d:nimuiHarfTtf`).
##
## Only TrueType `glyf` faces use HarfNim here: HarfNim's CFF outline decoder is not used by this path,
## so OpenType CFF (`OTTO`) faces leave `harfnimFace` nil and fall back to the Pixie `Typeface` pipeline.

import std/[options, math, unicode]
import pixie
import harfnim
import ./font_data

type HarfGlyphItem = tuple[gid: uint32, advance: float32]

proc shapeLineItems(sh: ShaperFont, text: string): seq[HarfGlyphItem] =
  ## Shapes one line and returns glyph ids and unscaled advances in font units (`sh` default scale = 1x upem).
  var buf = newBuffer()
  buf.pushStr(text)
  sh.shape(buf)
  result = newSeqOfCap[HarfGlyphItem](buf.len)
  for i in 0 ..< buf.len:
    result.add((buf.info[i].glyphId, float32(buf.pos[i].xAdvance)))

proc attachHarfnimFont*(fd: FontData, bytes: string) =
  ## Attaches a HarfNim shaper for TrueType `glyf` faces; leaves `harfnimFace` nil on CFF or parse failure.
  if fd.isNil or bytes.len < 12: return
  try:
    let sf = parseFontString(bytes, 0)
    if not sf.hasTable(tagFromStr("glyf").toU32()) or not sf.hasTable(tagFromStr("loca").toU32()):
      return
    if sf.unitsPerEm == 0 or sf.hheaAscender() - sf.hheaDescender() <= 0:
      return
    fd.harfnimFace = newShaperFont(sf)
  except CatchableError:
    discard

proc hasHarfnimFont*(fd: FontData): bool {.inline.} =
  not fd.isNil and not fd.harfnimFace.isNil

proc metricsSpan(sh: ShaperFont): tuple[asc, desc, span: float32] =
  let m = sh.hMetrics()
  let asc = float32(m.ascender)
  let desc = float32(m.descender)
  result = (asc, desc, asc - desc)

proc harfnimFontHeightPx*(sh: ShaperFont, size: float): float =
  ## Line height matching Pixie's `fontHeightPx` (`size` is the Kha/Kravur (ascent - descent) pixel height).
  if sh.isNil: return 0.0
  let (asc, desc, span) = sh.metricsSpan()
  if span <= 0: return 0.0
  let s = float32(size) / span
  result = float(round(asc * s) - round(desc * s))

proc harfnimLineWidthEm*(sh: ShaperFont, emPx: float, text: string): float =
  ## Shaped advance width in pixels for an explicit em size in pixels.
  if sh.isNil or text.len == 0: return 0.0
  let upem = float32(sh.unitsPerEm)
  if upem <= 0: return 0.0
  let pxPerUnit = float32(emPx) / upem
  var total = 0.0'f32
  for item in shapeLineItems(sh, text):
    total += item.advance * pxPerUnit
  result = float(total)

proc harfnimLineWidthPx*(sh: ShaperFont, size: float, text: string): float =
  ## Shaped advance width for a Kha/Kravur (ascent - descent) size `size` (same em scale as `kravurFont`).
  let (asc, desc, span) = sh.metricsSpan()
  if span <= 0 or sh.unitsPerEm == 0: return 0.0
  let emPx = float32(size) * float32(sh.unitsPerEm) / span
  result = harfnimLineWidthEm(sh, float(emPx), text)

proc fillGlyphOps(ctx: pixie.Context, ops: openArray[DrawOp], penX, baselineY: float32) =
  if ops.len == 0: return
  let path = newPath()
  for op in ops:
    case op.kind
    of moveTo:
      path.moveTo(penX + float32(op.to.x) / 64.0'f32, baselineY - float32(op.to.y) / 64.0'f32)
    of lineTo:
      path.lineTo(penX + float32(op.to.x) / 64.0'f32, baselineY - float32(op.to.y) / 64.0'f32)
    of quadraticTo:
      path.quadraticCurveTo(
        penX + float32(op.qCtrl.x) / 64.0'f32, baselineY - float32(op.qCtrl.y) / 64.0'f32,
        penX + float32(op.qTo.x) / 64.0'f32, baselineY - float32(op.qTo.y) / 64.0'f32)
    of cubicTo:
      path.bezierCurveTo(
        penX + float32(op.c1.x) / 64.0'f32, baselineY - float32(op.c1.y) / 64.0'f32,
        penX + float32(op.c2.x) / 64.0'f32, baselineY - float32(op.c2.y) / 64.0'f32,
        penX + float32(op.cTo.x) / 64.0'f32, baselineY - float32(op.cTo.y) / 64.0'f32)
    of closePath:
      path.closePath()
  try:
    ctx.fill(path, windingRule = NonZero)
  except PixieError:
    discard

proc harfnimDrawLineEm*(ctx: pixie.Context, sh: ShaperFont, emPx: float, text: string, x, baselineY: float32) =
  ## Draws one shaped line at explicit em pixel size and baseline Y. `ctx.fillStyle` set by caller.
  if ctx.isNil or sh.isNil or text.len == 0: return
  let upem = float32(sh.unitsPerEm)
  if upem <= 0: return
  let pxPerUnit = float32(emPx) / upem
  let items = shapeLineItems(sh, text)

  var ops: seq[DrawOp] = @[]
  let cb = proc(op: DrawOp) {.closure.} = ops.add(op)
  var penX = x
  for item in items:
    ops.setLen(0)
    discard sh.drawHintedGlyph(GlyphId(item.gid), float64(emPx), cb)
    if ops.len > 0:
      ctx.fillGlyphOps(ops, penX, baselineY)
    penX += item.advance * pxPerUnit

proc harfnimDrawLine*(ctx: pixie.Context, sh: ShaperFont, size: float, text: string, x, lineTopY: float32) =
  ## Draws one line inside a top-aligned line box (`size` = Kha/Kravur (ascent - descent) pixel height).
  if ctx.isNil or sh.isNil or text.len == 0: return
  let (asc, _, span) = sh.metricsSpan()
  if span <= 0 or sh.unitsPerEm == 0: return
  let pxPerUnit = float32(size) / span
  let baselineY = lineTopY + round(asc * pxPerUnit)
  let emPx = float32(size) * float32(sh.unitsPerEm) / span
  ctx.harfnimDrawLineEm(sh, float(emPx), text, x, baselineY)

proc harfnimRuneAdvancePx*(sh: ShaperFont, size: float, r: Rune): float =
  ## Unkernered advance of a single rune in pixels (matches `TextField.widthOfCharacters` semantics).
  if sh.isNil: return 0.0
  let (_, _, span) = sh.metricsSpan()
  if span <= 0: return 0.0
  let gOpt = sh.nominalGlyph(uint32(r))
  if not gOpt.isSome:
    return float(sh.hAdvance(GlyphId(0u32))) * (float32(size) / span)
  let adv = sh.hAdvance(gOpt.get())
  result = float(float32(adv) * (float32(size) / span))

proc harfnimDrawLineToImage*(img: pixie.Image, sh: ShaperFont, size: float, text: string, x, lineTopY: float32, col: pixie.Color) =
  if img.isNil: return
  let ctx = newContext(img)
  ctx.fillStyle = col
  harfnimDrawLine(ctx, sh, size, text, x, lineTopY)

proc harfnimDrawCenteredLine*(img: pixie.Image, sh: ShaperFont, emPx: float, text: string, x, centerY: float32,
                              col: pixie.Color, align: string = "left") =
  ## Draws one line with em size `emPx` centred vertically on `centerY` with horizontal alignment.
  if img.isNil or sh.isNil or text.len == 0: return
  let upem = float32(sh.unitsPerEm)
  if upem <= 0: return
  let k = float32(emPx) / upem
  var tx = x
  if align != "left":
    let w = float32(harfnimLineWidthEm(sh, emPx, text))
    if align == "center": tx -= w * 0.5'f32 else: tx -= w
  let m = sh.hMetrics()
  let ascPx = float32(m.ascender) * k
  let descPx = float32(m.descender) * k
  let baselineY = centerY - (round(ascPx) - round(descPx)) * 0.5'f32 + round(ascPx)
  let ctx = newContext(img)
  ctx.fillStyle = col
  ctx.harfnimDrawLineEm(sh, emPx, text, tx, baselineY)
