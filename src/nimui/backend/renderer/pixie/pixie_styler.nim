## Pixie painter for component styles: port of kha DefaultStyler + the SDF rounded-rect path.
##
## - No border radius  -> exact integer rectangles (row gradients, rect borders, stepped shadow)
## - Any border radius -> anti-aliased rounded rect, radius+1 (as the Kha SDF atlas), uniform border,
##   hard drop-shadow offset (+3,+3) at 15% black.

import std/[options, math]
import pixie
import ../../../styles/style
import ../../../filters/drop_shadow
import ../../../geom/rectangle
import ../../../geom/slice9
import ../../../util/variant
import ../../image_cache
import ./image_data
import ./image_display_impl

template div255(x: int): int =
  ## exact floor(x / 255) for 0 <= x <= 65535 (checked exhaustively in tools/test_blend_rect.nim)
  (x * 0x8081) shr 23

proc blendRect*(img: pixie.Image, x, y, w, h: int, rgb: int, alpha: float) =
  ## Exact integer rect source-over blend (premultiplied storage).
  if alpha <= 0: return
  let x0 = max(0, x); let y0 = max(0, y)
  let x1 = min(img.width, x + w); let y1 = min(img.height, y + h)
  if x1 <= x0 or y1 <= y0: return
  let a = clamp(int(round(alpha * 255)), 0, 255)
  let sr = div255(((rgb shr 16) and 0xFF) * a)
  let sg = div255(((rgb shr 8) and 0xFF) * a)
  let sb = div255((rgb and 0xFF) * a)
  let ia = 255 - a
  let stride = img.width
  if a == 255:
    # opaque: the destination does not matter, fill whole rows
    let px = rgbx(uint8(sr), uint8(sg), uint8(sb), 255'u8)
    for yy in y0 ..< y1:
      let row = cast[ptr UncheckedArray[ColorRGBX]](addr img.data[yy * stride + x0])
      for i in 0 ..< x1 - x0: row[i] = px
  else:
    for yy in y0 ..< y1:
      let row = cast[ptr UncheckedArray[ColorRGBX]](addr img.data[yy * stride + x0])
      for i in 0 ..< x1 - x0:
        let d = row[i]
        row[i] = rgbx(
          uint8(min(255, sr + div255(int(d.r) * ia))),
          uint8(min(255, sg + div255(int(d.g) * ia))),
          uint8(min(255, sb + div255(int(d.b) * ia))),
          uint8(min(255, a + div255(int(d.a) * ia))))

proc rgbOf(c: int): (float, float, float) =
  (float((c shr 16) and 0xFF), float((c shr 8) and 0xFF), float(c and 0xFF))

proc lerpRgb(c1, c2: int, t: float): int =
  let (r1, g1, b1) = rgbOf(c1)
  let (r2, g2, b2) = rgbOf(c2)
  (int(round(r1 + (r2 - r1) * t)) shl 16) or (int(round(g1 + (g2 - g1) * t)) shl 8) or int(round(b1 + (b2 - b1) * t))

proc pcolor(rgb: int, a: float = 1.0): pixie.Color =
  color(float32((rgb shr 16) and 0xFF) / 255, float32((rgb shr 8) and 0xFF) / 255,
        float32(rgb and 0xFF) / 255, float32(a))

proc hasRadius(s: Style): bool =
  (s.borderRadius.isSome and s.borderRadius.get() > 0) or
  (s.borderRadiusTopLeft.isSome and s.borderRadiusTopLeft.get() > 0) or
  (s.borderRadiusTopRight.isSome and s.borderRadiusTopRight.get() > 0) or
  (s.borderRadiusBottomLeft.isSome and s.borderRadiusBottomLeft.get() > 0) or
  (s.borderRadiusBottomRight.isSome and s.borderRadiusBottomRight.get() > 0)

proc effSize(side, shorthand: Option[float]): Option[float] =
  if side.isSome: side else: shorthand

proc effColor(side, shorthand: Option[int]): Option[int] =
  if side.isSome: side else: shorthand

proc side(a, fallback: Option[float]): float =
  if a.isSome: a.get() elif fallback.isSome: fallback.get() else: 0.0

proc sideC(a, fallback: Option[int]): Option[int] =
  if a.isSome: a else: fallback

proc fillPathLocal*(g: pixie.Image, p: Path, paint: Paint, x, y, w, h: float) =
  ## Fill `p` (which lies inside x, y, w, h) with a gradient/image paint using temporaries of the shape's size.
  let bx = max(0, int(floor(x)) - 1)
  let by = max(0, int(floor(y)) - 1)
  let bx1 = min(g.width, int(ceil(x + w)) + 1)
  let by1 = min(g.height, int(ceil(y + h)) + 1)
  if bx1 <= bx or by1 <= by: return
  let sub = newImage(bx1 - bx, by1 - by)
  let shift = vec2(-float32(bx), -float32(by))
  p.transform(translate(shift))
  let local = paint.copy()
  for i in 0 ..< local.gradientHandlePositions.len:
    local.gradientHandlePositions[i] = local.gradientHandlePositions[i] + shift
  sub.fillPath(p, local)
  g.draw(sub, translate(vec2(float32(bx), float32(by))))

# ---------------------------------------------------------------- rounded path
proc fillRounded(g: pixie.Image, x, y, w, h: float, tl, tr, br, bl: float,
                 bg1, bg2: Option[int], gradient: string, opacity: float) =
  if bg1.isNone: return
  let p = newPath()
  p.roundedRect(float32(x), float32(y), float32(w), float32(h), float32(tl), float32(tr), float32(br), float32(bl))
  let paint = newPaint(SolidPaint)
  if bg2.isSome and bg2.get() != bg1.get():
    if gradient == "horizontal":
      paint.kind = LinearGradientPaint
      paint.gradientHandlePositions = @[vec2(float32(x), float32(y + h / 2)), vec2(float32(x + w), float32(y + h / 2))]
    else:
      paint.kind = LinearGradientPaint
      paint.gradientHandlePositions = @[vec2(float32(x + w / 2), float32(y)), vec2(float32(x + w / 2), float32(y + h))]
    paint.gradientStops = @[ColorStop(color: pcolor(bg1.get(), opacity), position: 0),
                            ColorStop(color: pcolor(bg2.get(), opacity), position: 1)]
    # pixie allocates a mask and a paint image of the WHOLE target for every non-solid fill; draw into a
    # small image covering just this shape and composite that (same final blend, a fraction of the work)
    fillPathLocal(g, p, paint, x, y, w, h)
    return
  else:
    paint.color = pcolor(bg1.get(), opacity)
  g.fillPath(p, paint)

proc isCompoundBorder(st: Style): bool =
  let l = effSize(st.borderLeftSize, st.borderSize); let r = effSize(st.borderRightSize, st.borderSize)
  let t = effSize(st.borderTopSize, st.borderSize); let b = effSize(st.borderBottomSize, st.borderSize)
  var anyPos = false
  for x in [l, r, t, b]:
    if x.isSome and x.get() > 0: anyPos = true
  anyPos and not (l == r and l == t and l == b)

proc paintRounded(g: pixie.Image, st: Style, x, y, w, h: float, opacity: float, shadow: bool = false) =
  const radiusModifier = 1.0
  var tl, tr, br, bl = 0.0
  if st.borderRadius.isSome:
    tl = st.borderRadius.get() + radiusModifier; tr = tl; br = tl; bl = tl
  else:
    if st.borderRadiusTopLeft.isSome: tl = st.borderRadiusTopLeft.get() + radiusModifier
    if st.borderRadiusTopRight.isSome: tr = st.borderRadiusTopRight.get() + radiusModifier
    if st.borderRadiusBottomRight.isSome: br = st.borderRadiusBottomRight.get() + radiusModifier
    if st.borderRadiusBottomLeft.isSome: bl = st.borderRadiusBottomLeft.get() + radiusModifier

  var bgOpacity = opacity
  if st.opacity.isSome and st.opacity.get() != 1: bgOpacity *= st.opacity.get()
  var bg1 = st.backgroundColor
  var bg2 = st.backgroundColorEnd
  var borderColor = st.borderColor
  if borderColor.isNone:
    for c in [st.borderLeftColor, st.borderTopColor, st.borderBottomColor, st.borderRightColor]:
      if c.isSome: borderColor = c
  var border = 0.0
  for sz in [effSize(st.borderLeftSize, st.borderSize), effSize(st.borderTopSize, st.borderSize),
             effSize(st.borderBottomSize, st.borderSize), effSize(st.borderRightSize, st.borderSize)]:
    if sz.isSome and sz.get() > 0: border = max(border, sz.get())
  let szL = effSize(st.borderLeftSize, st.borderSize); let szR = effSize(st.borderRightSize, st.borderSize)
  let szT = effSize(st.borderTopSize, st.borderSize); let szB = effSize(st.borderBottomSize, st.borderSize)
  let nonUniform = border > 0 and not (szL == szR and szL == szT and szL == szB)
  if nonUniform and not shadow: border = 0.0   # compound border: drawn per side by the caller
  if shadow:
    bg1 = some(0); bg2 = none(int); borderColor = some(0)
    bgOpacity = opacity * 0.15
  let gradient = st.backgroundGradientStyle.get("vertical")

  if border > 0 and borderColor.isSome:
    let borderOpacity = if shadow: bgOpacity else: opacity
    if bg1.isSome:
      # outer = border colour, inset interior = background
      fillRounded(g, x, y, w, h, tl, tr, br, bl, borderColor, none(int), "vertical", borderOpacity)
      fillRounded(g, x + border, y + border, w - 2 * border, h - 2 * border,
                  max(0.0, tl - border), max(0.0, tr - border), max(0.0, br - border), max(0.0, bl - border),
                  bg1, bg2, gradient, bgOpacity)
    else:
      # no background: only a ring (even-odd outer minus inner)
      let ring = newPath()
      ring.roundedRect(float32(x), float32(y), float32(w), float32(h), float32(tl), float32(tr), float32(br), float32(bl))
      ring.roundedRect(float32(x + border), float32(y + border), float32(w - 2 * border), float32(h - 2 * border),
                       float32(max(0.0, tl - border)), float32(max(0.0, tr - border)),
                       float32(max(0.0, br - border)), float32(max(0.0, bl - border)))
      let paint = newPaint(SolidPaint)
      paint.color = pcolor(borderColor.get(), borderOpacity)
      g.fillPath(ring, paint, windingRule = EvenOdd)
  else:
    fillRounded(g, x, y, w, h, tl, tr, br, bl, bg1, bg2, gradient, bgOpacity)

# ---------------------------------------------------------------- plain rect path
proc drawShadow(g: pixie.Image, rgb: int, x, y, w, h: float, size: int, inset: bool, opacity: float) =
  let a = 9.0 / 255.0 * opacity
  if not inset:
    for i in 0 ..< size:
      blendRect(g, int(x) + i + 1, int(y + h) + 1 + i, int(w), 1, rgb, a)     # bottom
      blendRect(g, int(x + w) + 1 + i, int(y) + i + 1, 1, int(h) + 1, rgb, a)  # right
  else:
    for i in 0 ..< size:
      blendRect(g, int(x) + i, int(y) + i, int(w) - i, 1, rgb, a)             # top
      blendRect(g, int(x) + i, int(y) + i, 1, int(h) - i, rgb, a)             # left

proc paintSides(g: pixie.Image, st: Style, x, y, w, h: int, opacity: float) =
  let bl = effSize(st.borderLeftSize, st.borderSize); let br = effSize(st.borderRightSize, st.borderSize)
  let bt = effSize(st.borderTopSize, st.borderSize); let bb = effSize(st.borderBottomSize, st.borderSize)
  let cl = effColor(st.borderLeftColor, st.borderColor); let cr = effColor(st.borderRightColor, st.borderColor)
  let ct = effColor(st.borderTopColor, st.borderColor); let cb = effColor(st.borderBottomColor, st.borderColor)
  if bl.isSome and bl == br and bl == bb and bl == bt and cl.isSome and cl == cr and cl == cb and cl == ct:
    let bs = int(bl.get())
    let c = cl.get()
    blendRect(g, x, y, w, bs, c, opacity)
    blendRect(g, x, y + h - bs, w, bs, c, opacity)
    blendRect(g, x, y, bs, h, c, opacity)
    blendRect(g, x + w - bs, y, bs, h, c, opacity)
  else:
    if bt.isSome and bt.get() > 0 and ct.isSome:
      blendRect(g, x, y, w, int(bt.get()), ct.get(), opacity)
    if bb.isSome and bb.get() > 0 and cb.isSome:
      blendRect(g, x, y + h - int(bb.get()), w, int(bb.get()), cb.get(), opacity)
    if bl.isSome and bl.get() > 0 and cl.isSome:
      blendRect(g, x, y, int(bl.get()), h, cl.get(), opacity)
    if br.isSome and br.get() > 0 and cr.isSome:
      blendRect(g, x + w - int(br.get()), y, int(br.get()), h, cr.get(), opacity)

proc paintPlain(g: pixie.Image, st: Style, x, y, w, h: int, opacity: float) =
  if st.backgroundColor.isSome:
    let c1 = st.backgroundColor.get()
    if st.backgroundColorEnd.isSome and st.backgroundColorEnd.get() != c1:
      let c2 = st.backgroundColorEnd.get()
      let kind = st.backgroundGradientStyle.get("vertical")
      if kind == "vertical":
        for n in 0 ..< h:
          let t = if h <= 1: 0.0 else: n / (h - 1)
          blendRect(g, x, y + n, w, 1, lerpRgb(c1, c2, t), opacity)
      elif kind == "horizontal":
        for n in 0 ..< w:
          let t = if w <= 1: 0.0 else: n / (w - 1)
          blendRect(g, x + n, y, 1, h, lerpRgb(c1, c2, t), opacity)
    else:
      blendRect(g, x, y, w, h, c1, opacity * st.backgroundOpacity.get(1.0))

  paintSides(g, st, x, y, w, h, opacity)

proc paintBackgroundImage(g: pixie.Image, st: Style, x, y, w, h: float, opacity: float) =
  if st.backgroundImage.isNull: return
  let id = st.backgroundImage.toString()
  if id.len == 0: return
  let info = getImage(id)
  if info.data.isNil: return
  let img = info.data.image
  let op = opacity * st.backgroundOpacity.get(1.0)
  var trc = newRectangle(0, 0, float(info.width), float(info.height))
  if st.backgroundImageClipTop.isSome and st.backgroundImageClipLeft.isSome and
     st.backgroundImageClipBottom.isSome and st.backgroundImageClipRight.isSome:
    trc = newRectangle(st.backgroundImageClipLeft.get(), st.backgroundImageClipTop.get(),
                       st.backgroundImageClipRight.get() - st.backgroundImageClipLeft.get(),
                       st.backgroundImageClipBottom.get() - st.backgroundImageClipTop.get())
  if st.backgroundImageSliceTop.isSome and st.backgroundImageSliceLeft.isSome and
     st.backgroundImageSliceBottom.isSome and st.backgroundImageSliceRight.isSome:
    let slice = newRectangle(st.backgroundImageSliceLeft.get(), st.backgroundImageSliceTop.get(),
                             st.backgroundImageSliceRight.get() - st.backgroundImageSliceLeft.get(),
                             st.backgroundImageSliceBottom.get() - st.backgroundImageSliceTop.get())
    let rects = buildRects(w, h, trc.width, trc.height, slice)
    for i in 0 ..< rects.src.len:
      let s = rects.src[i]; let d = rects.dst[i]
      drawScaled(g, img, s.left + trc.left, s.top + trc.top, s.width, s.height,
                 x + d.left, y + d.top, d.width, d.height, op)
  elif st.backgroundImageRepeat.isSome and st.backgroundImageRepeat.get() == "stretch":
    drawScaled(g, img, trc.left, trc.top, trc.width, trc.height, x, y, w, h, op)
  else:
    drawScaled(g, img, trc.left, trc.top, trc.width, trc.height, x, y, trc.width, trc.height, op)

proc paintStyle*(g: pixie.Image, st: Style, x, y, w, h: float, opacity: float = 1.0) =
  if st.isNil or w <= 0 or h <= 0: return
  let ix = floor(x); let iy = floor(y); let iw = float(int(w)); let ih = float(int(h))    # floor, not trunc: x/y are region-relative (negative left of a damage region), floor(a - k) == floor(a) - k
  if iw <= 0 or ih <= 0: return
  var dropShadow: DropShadow = nil
  if st.filter.len > 0 and st.filter[0] of DropShadow: dropShadow = DropShadow(st.filter[0])

  if hasRadius(st):
    if not dropShadow.isNil and not dropShadow.inner:
      paintRounded(g, st, ix + 3, iy + 3, iw, ih, opacity, shadow = true)
    paintRounded(g, st, ix, iy, iw, ih, opacity)
    if isCompoundBorder(st): paintSides(g, st, int(ix), int(iy), int(iw), int(ih), opacity)
    paintBackgroundImage(g, st, ix, iy, iw, ih, opacity)
    return
  paintPlain(g, st, int(ix), int(iy), int(iw), int(ih), opacity)
  paintBackgroundImage(g, st, ix, iy, iw, ih, opacity)
  if not dropShadow.isNil:
    if dropShadow.inner:
      drawShadow(g, dropShadow.color, ix, iy, iw, ih, int(dropShadow.distance), true, opacity)
    else:
      drawShadow(g, dropShadow.color, ix - 1, iy - 1, iw, ih, int(dropShadow.distance), false, opacity)
