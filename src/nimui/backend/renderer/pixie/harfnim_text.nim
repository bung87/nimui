## Optional HarfNim-backed TrueType text measurement and outline rendering (`-d:nimuiHarfTtf`).
##
## Only TrueType `glyf` faces use HarfNim here: HarfNim's CFF outline decoder is not used by this path,
## so OpenType CFF (`OTTO`) faces leave `harfnimFace` nil and fall back to the Pixie `Typeface` pipeline.

import std/[options, math]
import pixie
import harfnim
import ./font_data

type HarfGlyphItem = tuple[gid: uint32, advance: float32]

proc shapeLineItems(sh: ShaperFont, text: string): seq[HarfGlyphItem] =
  ## Shapes one LTR line and returns glyph ids and unscaled advances in font units.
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
  let asc = float32(sh.font.hheaAscender())
  let desc = float32(sh.font.hheaDescender())
  result = (asc, desc, asc - desc)

proc harfnimFontHeightPx*(sh: ShaperFont, size: float): float =
  ## Line height matching Pixie's `fontHeightPx` for the same font size input.
  if sh.isNil: return 0.0
  let (asc, desc, span) = sh.metricsSpan()
  if span <= 0: return 0.0
  let s = float32(size) / span
  result = float(round(asc * s) - round(desc * s))

proc harfnimLineWidthPx*(sh: ShaperFont, size: float, text: string): float =
  ## Shaped advance width in pixels for `size` on the same em scale as `kravurFont`.
  if sh.isNil or text.len == 0: return 0.0
  let (_, _, span) = sh.metricsSpan()
  if span <= 0: return 0.0
  let pxPerUnit = float32(size) / span
  var total = 0.0'f32
  for item in shapeLineItems(sh, text):
    total += item.advance * pxPerUnit
  result = float(total)

proc harfnimDrawLine*(ctx: pixie.Context, sh: ShaperFont, size: float, text: string, x, lineTopY: float32) =
  ## Draws one shaped line using hinted outlines (`drawHintedGlyph` returns 26.6 px offsets, y up).
  ## `ctx.fillStyle` must be set by the caller. Empty-outline glyphs still advance the pen.
  if ctx.isNil or sh.isNil or text.len == 0: return
  let (asc, _, span) = sh.metricsSpan()
  if span <= 0: return
  let pxPerUnit = float32(size) / span
  let baselineY = lineTopY + round(asc * pxPerUnit)
  let ppem = float64(size) * float64(sh.unitsPerEm) / float64(span)
  let items = shapeLineItems(sh, text)

  var ops: seq[DrawOp] = @[]
  let cb = proc(op: DrawOp) {.closure.} = ops.add(op)
  var penX = x
  for item in items:
    ops.setLen(0)
    discard sh.drawHintedGlyph(GlyphId(item.gid), ppem, cb)
    if ops.len > 0:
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
    penX += item.advance * pxPerUnit
