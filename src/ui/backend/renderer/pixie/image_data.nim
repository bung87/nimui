## Backend image representation: a Pixie Image (premultiplied RGBX) plus cached size.
import std/strutils
import pixie
import pixie/fileformats/svg

type
  ImageData* = ref object of RootObj
    image*: pixie.Image
    width*: int
    height*: int

proc newImageData*(img: pixie.Image): ImageData =
  ImageData(image: img, width: img.width, height: img.height)


proc svgAttr(tag, name: string): float =
  let k = tag.find(" " & name & "=\"")
  if k < 0: return 0
  let a = k + name.len + 3
  let b = tag.find('"', a)
  if b < 0: return 0
  var v = tag[a ..< b].strip()
  if v.endsWith("px"): v = v[0 ..< v.len - 2]
  try: parseFloat(v) except ValueError: 0

proc decodeImageSized*(bytes: string): pixie.Image =
  ## decodeImage, but an SVG with width/height attributes renders at that size (pixie always uses the viewBox size)
  let head = bytes[0 ..< min(bytes.len, 2048)]
  let k = head.find("<svg")
  if k >= 0:
    let e = head.find('>', k)
    if e > k:
      let tag = head[k .. e]
      let w = svgAttr(tag, "width")
      let h = svgAttr(tag, "height")
      if w >= 1 and h >= 1 and tag.contains("viewBox"):
        try: return newImage(parseSvg(bytes, int(w), int(h)))
        except PixieError: discard
  decodeImage(bytes)
