## SDL3/Pixie assets backend: resolves resource ids against embedded assets, then the filesystem,
## and decodes images/fonts into Pixie types.

import std/[os, strutils]
import pixie
import ../../../assets/image_info
import ../../../assets/font_info
import ./assets_base
import ./image_data
import ./font_data
when defined(nimuiHarfTtf):
  import ./harfnim_text
import ../../embedded_assets
import ../../../styles/composite_style_sheet   # styleScale
export assets_base

type
  AssetsImpl* = ref object of AssetsBase

proc readResourceBytes*(resourceId: string, found: var bool): string =
  ## embedded -> as-given path -> <assets dir>/<id> -> <exe dir>/assets/<id>
  found = true
  if hasEmbedded(resourceId): return getEmbedded(resourceId)
  var cands = @[resourceId, assetsDirOnDisk() / resourceId, getAppDir() / "assets" / resourceId]
  for root in assetRoots(): cands.add root / resourceId
  for cand in cands:
    if fileExists(cand):
      try: return readFile(cand)
      except IOError: discard
  found = false

proc extensionFromMagicBytes*(bytes: string): string =
  if bytes.len >= 3 and bytes[0] == '\xFF' and bytes[1] == '\xD8' and bytes[2] == '\xFF': "jpeg"
  elif bytes.len >= 8 and bytes[0 .. 7] == "\x89PNG\r\n\x1A\n": "png"
  elif bytes.len >= 3 and bytes[0 .. 2] == "GIF": "gif"
  elif bytes.len >= 2 and bytes[0 .. 1] == "BM": "bmp"
  else: ""

method getTextDelegate*(self: AssetsImpl, resourceId: string): string =
  var found: bool
  let b = readResourceBytes(resourceId, found)
  if found: b else: ""

method imageFromBytes*(self: AssetsImpl, bytes: string, callback: proc(info: ImageInfo) {.closure.}) =
  try:
    let img = decodeImageSized(bytes)
    callback(ImageInfo(data: newImageData(img), width: img.width, height: img.height))
  except PixieError, IOError, ValueError:
    callback(ImageInfo())

proc retinaName(filename: string): string =
  let (dir, name, ext) = splitFile(filename)
  (if dir.len > 0: dir & "/" else: "") & name & "@2x" & ext

method imageFromFile*(self: AssetsImpl, filename: string, callback: proc(info: ImageInfo) {.closure.}) =
  var found: bool
  # HiDPI: prefer `name@2x.ext` when it exists. It is reported at half its pixel size (its logical size), so the
  # scaled natural size (logical * scale) maps 1:1 onto its pixels instead of stretching the 1x bitmap.
  if styleScale >= 1.5 and not filename.contains("@2x"):
    let hi = readResourceBytes(retinaName(filename), found)
    if found:
      try:
        let img = decodeImageSized(hi)
        callback(ImageInfo(data: newImageData(img), width: max(1, img.width div 2), height: max(1, img.height div 2)))
        return
      except PixieError, IOError, ValueError: discard
  let bytes = readResourceBytes(filename, found)
  if not found:
    callback(ImageInfo())
    return
  self.imageFromBytes(bytes, callback)

const monoFontPaths = [
  "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf", "/usr/share/fonts/dejavu/DejaVuSansMono.ttf",
  "/usr/share/fonts/TTF/DejaVuSansMono.ttf", "/usr/share/fonts/truetype/liberation/LiberationMono-Regular.ttf",
  "/usr/share/fonts/liberation/LiberationMono-Regular.ttf", "/usr/share/fonts/truetype/noto/NotoSansMono-Regular.ttf",
  "/System/Library/Fonts/Menlo.ttc", "/System/Library/Fonts/Monaco.ttf", "/Library/Fonts/Courier New.ttf",
  "C:\\Windows\\Fonts\\consola.ttf", "C:\\Windows\\Fonts\\cour.ttf"]

proc isGenericMono(resourceId: string): bool =
  var n = resourceId.toLowerAscii()
  let slash = max(n.rfind('/'), n.rfind('\\'))
  if slash >= 0: n = n[slash + 1 .. ^1]
  let dot = n.rfind('.')
  if dot > 0: n = n[0 ..< dot]
  n in ["mono", "monospace", "courier", "consolas"]

const defaultFontId = "styles/default/Roboto-Regular.ttf"

proc loadFontBytes(bytes: string): FontData =
  when defined(nimuiHarfTtf):
    # TrueType faces are served entirely by HarfNim: skip loading Pixie's Typeface (and its `buf`/glyph cache).
    result = FontData(name: "", pointSize: 14.0)
    attachHarfnimFont(result, bytes)
    if hasHarfnimFont(result): return result
  try:
    let tf = if bytes.len >= 4 and bytes[0 .. 3] == "OTTO": parseOtf(bytes) else: parseTtf(bytes)
    result = newFontData("", tf)
  except PixieError, IOError, ValueError:
    result = nil

proc boldSiblingId(resourceId: string): string =
  ## "styles/default/Roboto-Regular.ttf" -> "styles/default/Roboto-Bold.ttf" ("" when the name has no Regular part)
  let i = resourceId.toLowerAscii().rfind("regular")
  if i < 0: "" else: resourceId[0 ..< i] & "Bold" & resourceId[i + 7 .. ^1]

proc attachBold(fd: FontData, resourceId: string) =
  let sib = boldSiblingId(resourceId)
  if fd.isNil or sib.len == 0: return
  var found: bool
  let bytes = readResourceBytes(sib, found)
  if not found: return
  let b = loadFontBytes(bytes)
  if not b.isNil: b.name = sib; fd.bold = b

method getFontInternal*(self: AssetsImpl, resourceId: string, callback: proc(info: FontInfo) {.closure.}) =
  ## A font that cannot be resolved must not make the text vanish (nil font data = nothing drawn): generic monospace
  ## names (the DOM backend maps them to a CSS family stack) try common system fonts, anything else falls back
  ## to the default theme font. A "...Regular..." font also loads its "...Bold..." sibling for bold text.
  var found: bool
  var sourceId = resourceId            # the resource the bytes came from ("" = a system font: no bold sibling)
  var bytes = readResourceBytes(resourceId, found)
  if not found and isGenericMono(resourceId):
    sourceId = ""
    for path in monoFontPaths:
      if fileExists(path):
        try:
          bytes = readFile(path); found = true; break
        except IOError: discard
  if not found:
    sourceId = defaultFontId
    bytes = readResourceBytes(defaultFontId, found)
  if not found:
    callback(FontInfo(name: resourceId, data: nil))
    return
  var fd = loadFontBytes(bytes)
  if fd.isNil and sourceId != defaultFontId:   # e.g. a .ttc collection pixie cannot parse
    sourceId = defaultFontId
    bytes = readResourceBytes(defaultFontId, found)
    if found: fd = loadFontBytes(bytes)
  if not fd.isNil:
    fd.name = resourceId
    if sourceId.len > 0: fd.attachBold(sourceId)
  callback(FontInfo(name: resourceId, data: fd))

proc imageInfoFromImageData*(self: AssetsImpl, d: ImageData): ImageInfo =
  ImageInfo(data: d, width: d.width, height: d.height)

proc newAssetsImpl*(): AssetsImpl = AssetsImpl()
