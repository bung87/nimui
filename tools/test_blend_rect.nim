## the optimised pixie_styler.blendRect must give exactly the pixels of the original per-pixel implementation
import std/[random, math]
import pixie
import ../src/nimui/backend/renderer/pixie/pixie_styler
var failures = 0
proc reference(img: pixie.Image, x, y, w, h: int, rgb: int, alpha: float) =
  if alpha <= 0: return
  let x0 = max(0, x); let y0 = max(0, y)
  let x1 = min(img.width, x + w); let y1 = min(img.height, y + h)
  if x1 <= x0 or y1 <= y0: return
  let a = clamp(int(round(alpha * 255)), 0, 255)
  let sr = ((rgb shr 16) and 0xFF) * a div 255
  let sg = ((rgb shr 8) and 0xFF) * a div 255
  let sb = (rgb and 0xFF) * a div 255
  let ia = 255 - a
  for yy in y0 ..< y1:
    for xx in x0 ..< x1:
      let d = img.unsafe[xx, yy]
      img.unsafe[xx, yy] = rgbx(
        uint8(min(255, sr + int(d.r) * ia div 255)),
        uint8(min(255, sg + int(d.g) * ia div 255)),
        uint8(min(255, sb + int(d.b) * ia div 255)),
        uint8(min(255, a + int(d.a) * ia div 255)))
var rnd = initRand(12345)
var cases = 0
for iter in 0 ..< 400:
  let a = newImage(37, 23)
  let b = newImage(37, 23)
  for i in 0 ..< a.data.len:
    let px = rgbx(uint8(rnd.rand(255)), uint8(rnd.rand(255)), uint8(rnd.rand(255)), uint8(rnd.rand(255)))   # includes invalid premultiplied values
    a.data[i] = px; b.data[i] = px
  for k in 0 ..< 6:
    let x = rnd.rand(-10 .. 40); let y = rnd.rand(-10 .. 30)
    let w = rnd.rand(0 .. 45); let h = rnd.rand(0 .. 30)
    let rgb = rnd.rand(0xFFFFFF)
    let al = [0.0, 1.0, 0.5, 0.004, 0.996, rnd.rand(1.0)][rnd.rand(5)]
    blendRect(a, x, y, w, h, rgb, al)
    reference(b, x, y, w, h, rgb, al)
    inc cases
  if a.data != b.data:
    inc failures
    if failures < 4: echo "FAIL  pixels differ in iteration ", iter
echo "compared ", cases, " random blends"
var allDiv = true
for v in 0 .. 65025:
  if (v * 0x8081) shr 23 != v div 255: allDiv = false
if not allDiv:
  echo "FAIL  div255 identity"
  inc failures
echo "failures: ", failures
