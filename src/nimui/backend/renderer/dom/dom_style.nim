## Style -> CSS mapping for the DOM backend (counterpart of pixie_styler.nim).
## A component's look is split in two layers inside its element:
##   styleEl : background colour / gradient, border, radius, shadow  (CSS box, drawn *inside* the box)
##   sliceEl : background image cells (1 for plain/stretch, 9 for 9-slice)
import std/[options, math, strutils]
import ../../../styles/style
import ../../../filters/filter
import ../../../filters/drop_shadow
import ../../../filters/box_shadow
import ../../../filters/outline
import ../../../filters/blur
import ../../../filters/brightness
import ../../../filters/contrast
import ../../../filters/grayscale
import ../../../filters/tint
import ../../../filters/hue_rotate
import ../../../filters/invert
import ../../../filters/saturate
import ../../../geom/rectangle
import ../../../geom/slice9
import ../../../util/variant
import ../../image_cache
import ../../image_data

proc rgba(rgb: int, a: float = 1.0): string =
  "rgba(" & $((rgb shr 16) and 0xFF) & "," & $((rgb shr 8) and 0xFF) & "," & $(rgb and 0xFF) & "," & $clamp(a, 0.0, 1.0) & ")"

proc px(v: float): string = $round(v, 2) & "px"

proc eff[T](side, shorthand: Option[T]): Option[T] =
  if side.isSome: side else: shorthand

proc borderCss(st: Style): string =
  let sizes = [eff(st.borderTopSize, st.borderSize), eff(st.borderRightSize, st.borderSize),
               eff(st.borderBottomSize, st.borderSize), eff(st.borderLeftSize, st.borderSize)]
  let cols = [eff(st.borderTopColor, st.borderColor), eff(st.borderRightColor, st.borderColor),
              eff(st.borderBottomColor, st.borderColor), eff(st.borderLeftColor, st.borderColor)]
  let names = ["top", "right", "bottom", "left"]
  let op = st.borderOpacity.get(1.0)
  for i in 0 .. 3:
    if sizes[i].isSome and sizes[i].get() > 0 and cols[i].isSome:
      result.add "border-" & names[i] & ":" & px(sizes[i].get()) & " solid " & rgba(cols[i].get(), op) & ";"

proc radiusCss(st: Style): string =
  proc corner(c, all: Option[float]): float = (if c.isSome: c.get() elif all.isSome: all.get() else: 0.0)
  let tl = corner(st.borderRadiusTopLeft, st.borderRadius)
  let tr = corner(st.borderRadiusTopRight, st.borderRadius)
  let br = corner(st.borderRadiusBottomRight, st.borderRadius)
  let bl = corner(st.borderRadiusBottomLeft, st.borderRadius)
  if tl > 0 or tr > 0 or br > 0 or bl > 0:
    result = "border-radius:" & px(tl) & " " & px(tr) & " " & px(br) & " " & px(bl) & ";"

proc shadowCss(st: Style): string =
  ## drop-shadow and box-shadow filters become one CSS box-shadow list; outline becomes a CSS outline
  var shadows: seq[string]
  var outline = ""
  for f in st.filter:
    if f of DropShadow:
      let d = DropShadow(f)
      let rad = d.angle * PI / 180.0
      shadows.add (if d.inner: "inset " else: "") & px(round(cos(rad) * d.distance, 1)) & " " &
                  px(round(sin(rad) * d.distance, 1)) & " " & px(max(d.blurX, d.blurY)) & " " & rgba(d.color, d.alpha)
    elif f of BoxShadow:
      let b = BoxShadow(f)
      shadows.add (if b.inset: "inset " else: "") & px(b.offsetX) & " " & px(b.offsetY) & " " &
                  px(b.blurRadius) & " " & px(b.spreadRadius) & " " & rgba(b.color, b.alpha)
    elif f of Outline:
      let o = Outline(f)
      outline = "outline:" & $o.size & "px solid " & rgba(o.color) & ";"
  if shadows.len > 0: result = "box-shadow:" & shadows.join(",") & ";"
  result.add outline

proc filterFunctions(filters: seq[Filter]): string =
  for f in filters:
    if f of Blur: result.add " blur(" & px(Blur(f).amount) & ")"
    elif f of Brightness: result.add " brightness(" & $Brightness(f).multiplier & ")"
    elif f of Contrast: result.add " contrast(" & $Contrast(f).multiplier & ")"
    elif f of Grayscale: result.add " grayscale(" & $Grayscale(f).amount & ")"
    elif f of HueRotate: result.add " hue-rotate(" & $HueRotate(f).angleDegree & "deg)"
    elif f of Invert: result.add " invert(" & $Invert(f).multiplier & ")"
    elif f of Saturate: result.add " saturate(" & $Saturate(f).multiplier & ")"
    elif f of Tint:
      # rgb blended towards the tint colour, alpha kept (same maths as the pixie renderer)
      let t = Tint(f)
      let a = t.amount
      let k = 1.0 - a
      let cr = float((t.color shr 16) and 0xff) / 255.0 * a
      let cg = float((t.color shr 8) and 0xff) / 255.0 * a
      let cb = float(t.color and 0xff) / 255.0 * a
      result.add " url(\"data:image/svg+xml;utf8,<svg xmlns='http://www.w3.org/2000/svg'><filter id='t' color-interpolation-filters='sRGB'><feColorMatrix type='matrix' values='" &
        $k & " 0 0 0 " & $cr & " 0 " & $k & " 0 0 " & $cg & " 0 0 " & $k & " 0 " & $cb & " 0 0 0 1 0'/></filter></svg>#t\")"

proc elementFilterCss*(st: Style): string =
  ## `filter` / `backdrop-filter` for the component element (affects the component and its children)
  if st.isNil: return ""
  let f = filterFunctions(st.filter)
  if f.len > 0: result.add "filter:" & f.strip() & ";"
  let bf = filterFunctions(st.backdropFilter)
  if bf.len > 0: result.add "backdrop-filter:" & bf.strip() & ";-webkit-backdrop-filter:" & bf.strip() & ";"

proc styleCssCompute(st: Style): string =
  ## CSS for the style layer (position/size are set by the caller)
  if st.isNil: return ""
  if st.backgroundColor.isSome:
    let c1 = st.backgroundColor.get()
    let bo = st.backgroundOpacity.get(1.0)
    if st.backgroundColorEnd.isSome and st.backgroundColorEnd.get() != c1:
      let dir = if st.backgroundGradientStyle.get("vertical") == "horizontal": "to right" else: "to bottom"
      result.add "background:linear-gradient(" & dir & "," & rgba(c1, bo) & "," & rgba(st.backgroundColorEnd.get(), bo) & ");"
    else:
      result.add "background:" & rgba(c1, bo) & ";"
  result.add borderCss(st)
  result.add radiusCss(st)
  result.add shadowCss(st)

# Styles are shared between components of the same kind and never changed after they have been assigned, so the css of a
# style object is computed once (a WeakMap keyed by the object: no stale entries, collected with the style).
proc memoHas(o: Style): bool {.importjs: "(function(o){ var m = (self.__nimStyleCss || (self.__nimStyleCss = new WeakMap())); return m.has(o); })(#)".}
proc memoGet(o: Style): string {.importjs: "self.__nimStyleCss.get(#)".}
proc memoSet(o: Style, v: string) {.importjs: "self.__nimStyleCss.set(#, #)".}

proc styleCss*(st: Style): string =
  if st.isNil: return ""
  if memoHas(st): return memoGet(st)
  result = styleCssCompute(st)
  memoSet(st, result)

type SliceCell* = object
  x*, y*, w*, h*: float          ## destination rect inside the component
  url*: string
  bgW*, bgH*, bgX*, bgY*: float  ## CSS background-size / -position that select the source rect

proc makeCell*(url: string, imgW, imgH: float, sx, sy, sw, sh, dx, dy, dw, dh: float): SliceCell =
  let fx = dw / sw
  let fy = dh / sh
  SliceCell(x: dx, y: dy, w: dw, h: dh, url: url, bgW: imgW * fx, bgH: imgH * fy, bgX: -sx * fx, bgY: -sy * fy)

proc backgroundCells*(st: Style, w, h: float): seq[SliceCell] =
  ## Mirrors pixie_styler.paintBackgroundImage (clip rect, 9-slice, stretch / natural size)
  if st.isNil or st.backgroundImage.isNull: return
  let id = st.backgroundImage.toString()
  if id.len == 0: return
  let info = getImage(id)
  if info.data.isNil: return
  let iw = float(info.width)
  let ih = float(info.height)
  let url = info.data.url
  var trc = newRectangle(0, 0, iw, ih)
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
      if s.width <= 0 or s.height <= 0 or d.width <= 0 or d.height <= 0: continue
      result.add makeCell(url, iw, ih, s.left + trc.left, s.top + trc.top, s.width, s.height, d.left, d.top, d.width, d.height)
  elif st.backgroundImageRepeat.isSome and st.backgroundImageRepeat.get() == "stretch":
    if trc.width > 0 and trc.height > 0:
      result.add makeCell(url, iw, ih, trc.left, trc.top, trc.width, trc.height, 0, 0, w, h)
  else:
    if trc.width > 0 and trc.height > 0:
      result.add makeCell(url, iw, ih, trc.left, trc.top, trc.width, trc.height, 0, 0, trc.width, trc.height)

proc cellCss*(c: SliceCell, opacity: float, pixelated: bool): string =
  "position:absolute;left:" & px(c.x) & ";top:" & px(c.y) & ";width:" & px(c.w) & ";height:" & px(c.h) &
  ";background-image:url(\"" & c.url & "\");background-repeat:no-repeat;background-size:" & px(c.bgW) & " " & px(c.bgH) &
  ";background-position:" & px(c.bgX) & " " & px(c.bgY) & ";" &
  (if opacity < 1.0: "opacity:" & $opacity & ";" else: "") &
  (if pixelated: "image-rendering:pixelated;" else: "")
