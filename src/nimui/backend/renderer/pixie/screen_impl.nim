## Pixie renderer entry points. Together with `frame_pump` this is everything a platform needs:
##   FrameBuffer / newFrameBuffer / renderFrame / framePixels  (raster output the platform presents)
import std/os
import pixie
import ../../../core/screen
import ../../frame_pump
export frame_pump

import ./component_impl
import ./damage
export damage

type
  FrameBuffer* = pixie.Image          ## RGBA8 raster, straight from pixie
  BackgroundColor* = ColorRGBX

const rasterOutput* = true            ## this renderer produces pixels a platform has to present

proc defaultBackground*(): BackgroundColor = rgbx(255, 255, 255, 255)
proc newFrameBuffer*(w, h: int): FrameBuffer = newImage(w, h)
proc frameWidth*(fb: FrameBuffer): int = fb.width
proc frameHeight*(fb: FrameBuffer): int = fb.height
proc frameStride*(fb: FrameBuffer): int = fb.width * 4
proc framePixels*(fb: FrameBuffer): pointer = cast[pointer](addr fb.data[0])

proc renderScreen*(target: pixie.Image, background: ColorRGBX = rgbx(255, 255, 255, 255)) =
  target.fill(background)
  for root in screen.instance().rootComponents:
    renderTo(root, target)

proc renderFrame*(fb: FrameBuffer, background: BackgroundColor) =
  renderScreen(fb, background)

var gLayers: seq[pixie.Image]

proc renderFrameDamage*(fb: FrameBuffer, background: BackgroundColor, full: bool): tuple[skip: bool, rects: seq[Rect4]] =
  ## Incremental `renderFrame` (see damage.nim): only the damaged rectangles of `fb` are re-rendered. Returns the
  ## rectangles that changed, or skip = true when nothing did (the platform then neither rasterises nor presents).
  inc gStats.frames
  if full: invalidateAllPaint()
  let d = computeDamage(fb)
  if d.full:
    inc gStats.full
    renderScreen(fb, background)
    result = (false, @[(0, 0, fb.width, fb.height)])
  elif d.empty:
    inc gStats.skipped
    result = (true, @[])
  else:
    inc gStats.partial
    for ri in 0 ..< d.rects.len:
      let r = d.rects[ri]
      let w = r.x1 - r.x0; let h = r.y1 - r.y0
      while gLayers.len <= ri: gLayers.add nil
      if gLayers[ri].isNil or gLayers[ri].width != w or gLayers[ri].height != h: gLayers[ri] = newImage(w, h)
      let layer = gLayers[ri]
      layer.fill(background)
      renderRegion(screen.instance().rootComponents, layer, r.x0, r.y0, r.x1, r.y1, float(fb.width), float(fb.height))
      for row in 0 ..< h:
        copyMem(addr fb.data[(r.y0 + row) * fb.width + r.x0], addr layer.data[row * w], w * 4)
    result = (false, d.rects)
  if gCheck:
    let ref0 = newImage(fb.width, fb.height)
    renderScreen(ref0, background)
    var bad = 0; var maxd = 0; var bx0 = fb.width; var by0 = fb.height; var bx1 = 0; var by1 = 0
    for y in 0 ..< fb.height:
      for x in 0 ..< fb.width:
        let a = fb.data[y * fb.width + x]; let b = ref0.data[y * fb.width + x]
        if a != b:
          maxd = max(maxd, max(max(abs(int(a.r) - int(b.r)), abs(int(a.g) - int(b.g))), abs(int(a.b) - int(b.b))))
          inc bad; bx0 = min(bx0, x); by0 = min(by0, y); bx1 = max(bx1, x); by1 = max(by1, y)
    if bad > 0:
      stderr.writeLine "DAMAGE MISMATCH px=" & $bad & " maxdiff=" & $maxd & " bbox=" & $bx0 & "," & $by0 & "-" & $bx1 & "," & $by1 &
        " damage=" & (if d.full: "full" elif d.empty: "empty" else: $d.rects)
      if getEnv("NIMUI_DAMAGE_DUMP").len > 0 and maxd > 20:
        fb.writeFile("/tmp/dmg_inc.png"); ref0.writeFile("/tmp/dmg_ref.png")
      copyMem(addr fb.data[0], addr ref0.data[0], fb.width * fb.height * 4)
      result = (false, @[(0, 0, fb.width, fb.height)])
