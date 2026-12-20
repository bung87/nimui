## Font helpers reproducing Kha/Kravur sizing on top of Pixie.
##
## Kha (stb_truetype) interprets a font "size" as the *pixel height* (ascent - descent),
## whereas Pixie's Font.size is the em size. For Arial 14 that is ~12.5px em instead of 14px,
## so we convert to keep text metrics identical to HaxeUI-Kha.

import std/[math, unicode]
import pixie

proc pixelHeightScale*(tf: Typeface): float32 =
  ## font-units -> pixels so that (ascent - descent) == size
  let h = tf.ascent - tf.descent
  if h <= 0: 0 else: 1.0'f32 / h

proc fontHeightPx*(tf: Typeface, size: float): float32 =
  ## Kravur height: round(ascent*s) - round(descent*s)
  let s = float32(size) * pixelHeightScale(tf)
  round(tf.ascent * s) - round(tf.descent * s)

proc kravurFont*(tf: Typeface, size: float): Font =
  if tf.isNil: return nil
  let k = pixelHeightScale(tf)
  result = newFont(tf)
  result.size = float32(size) * tf.scale * k          # em size in px
  result.lineHeight = fontHeightPx(tf, size)

proc ascentPx*(tf: Typeface, size: float): float32 =
  round(tf.ascent * float32(size) * pixelHeightScale(tf))

proc fontHeight*(f: Font, size: float): float =
  float(fontHeightPx(f.typeface, size))

proc textWidthPx*(f: Font, text: string): float =
  if f.isNil or text.len == 0: return 0
  float(f.layoutBounds(text).x)
