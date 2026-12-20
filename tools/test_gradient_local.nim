## fillPathLocal (gradient into a shape sized image, then composite) must match pixie's own full-target fillPath (up to float32 rounding on a few edge pixels)
import std/[random, math]
import pixie
import ../src/nimui/backend/renderer/pixie/pixie_styler
var failures = 0
var maxDiff = 0
var differing = 0
var rnd = initRand(777)
proc mk(x, y, w, h, r: float, horizontal: bool, a: float): (Path, Paint) =
  let p = newPath()
  p.roundedRect(float32(x), float32(y), float32(w), float32(h), float32(r), float32(r), float32(r), float32(r))
  let paint = newPaint(LinearGradientPaint)
  if horizontal: paint.gradientHandlePositions = @[vec2(float32(x), float32(y + h / 2)), vec2(float32(x + w), float32(y + h / 2))]
  else: paint.gradientHandlePositions = @[vec2(float32(x + w / 2), float32(y)), vec2(float32(x + w / 2), float32(y + h))]
  paint.gradientStops = @[ColorStop(color: color(0.9, 0.2, 0.1, a), position: 0), ColorStop(color: color(0.1, 0.3, 0.9, a), position: 1)]
  (p, paint)
for iter in 0 ..< 300:
  let g1 = newImage(160, 120)
  g1.fill(rgba(200, 220, 240, 255))
  let g2 = g1.copy()
  let x = rnd.rand(-30.0 .. 150.0); let y = rnd.rand(-30.0 .. 110.0)
  let w = rnd.rand(1.0 .. 120.0); let h = rnd.rand(1.0 .. 80.0)
  let r = rnd.rand(0.0 .. 12.0); let hz = rnd.rand(1) == 0; let a = [1.0, 0.5, 0.8][rnd.rand(2)]
  let (p1, pa1) = mk(x, y, w, h, r, hz, a)
  g1.fillPath(p1, pa1)
  let (p2, pa2) = mk(x, y, w, h, r, hz, a)
  fillPathLocal(g2, p2, pa2, x, y, w, h)
  var bad = false
  for i in 0 ..< g1.data.len:
    let a1 = g1.data[i]; let b1 = g2.data[i]
    let d = max(max(abs(int(a1.r) - int(b1.r)), abs(int(a1.g) - int(b1.g))), max(abs(int(a1.b) - int(b1.b)), abs(int(a1.a) - int(b1.a))))
    if d > 0: (inc differing; bad = true)
    maxDiff = max(maxDiff, d)
  if bad and failures < 3: echo "note: iteration ", iter, " has differing pixels (max so far ", maxDiff, ")"
echo "differing pixels over 300 shapes: ", differing, ", max channel difference: ", maxDiff
# float32 rounding of the shifted path / gradient handles: not bit identical, but a handful of edge pixels by a few levels at most
let totalPixels = 300 * 160 * 120
if maxDiff > 6 or float(differing) / float(totalPixels) > 0.0001:
  echo "FAIL  difference too large (", differing, " pixels, max ", maxDiff, ")"
  inc failures
echo "failures: ", failures
