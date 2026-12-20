## DOM assets backend (base): images are handed to the browser as blob URLs; sizes are read from the
## file header so callers get an ImageInfo synchronously, exactly like the pixie backend.
import std/strutils
import ../../../assets/image_info
import ../../../assets/font_info
import ../../image_data
import ../../font_data
import ../../render_hooks
import ../../web/dom_util

type
  AssetsBase* = ref object of RootObj

proc newAssetsBase*(): AssetsBase = AssetsBase()

proc be16(b: string, o: int): int = (int(b[o]) shl 8) or int(b[o + 1])
proc be32(b: string, o: int): int = (be16(b, o) shl 16) or be16(b, o + 2)
proc le16(b: string, o: int): int = int(b[o]) or (int(b[o + 1]) shl 8)
proc le32(b: string, o: int): int = le16(b, o) or (le16(b, o + 2) shl 16)

proc imageMime*(bytes: string): string =
  if bytes.len >= 8 and bytes[0] == '\x89' and bytes[1] == 'P': "image/png"
  elif bytes.len >= 3 and bytes[0] == '\xFF' and bytes[1] == '\xD8': "image/jpeg"
  elif bytes.len >= 3 and bytes[0 .. 2] == "GIF": "image/gif"
  elif bytes.len >= 2 and bytes[0 .. 1] == "BM": "image/bmp"
  elif bytes.len >= 12 and bytes[0 .. 3] == "RIFF" and bytes[8 .. 11] == "WEBP": "image/webp"
  else:
    let head = bytes[0 ..< min(bytes.len, 256)].toLowerAscii()
    if "<svg" in head: "image/svg+xml" else: ""

proc imageSizeFromBytes*(bytes: string, mime: string): (int, int) =
  ## intrinsic size without decoding; (0, 0) when unknown
  case mime
  of "image/png": (if bytes.len >= 24: (be32(bytes, 16), be32(bytes, 20)) else: (0, 0))
  of "image/gif": (if bytes.len >= 10: (le16(bytes, 6), le16(bytes, 8)) else: (0, 0))
  of "image/bmp": (if bytes.len >= 26: (le32(bytes, 18), abs(le32(bytes, 22))) else: (0, 0))
  of "image/jpeg":
    var i = 2
    while i + 9 < bytes.len:
      if bytes[i] != '\xFF': inc i; continue
      let m = int(bytes[i + 1])
      if m in 0xC0 .. 0xCF and m notin [0xC4, 0xC8, 0xCC]:
        return (be16(bytes, i + 7), be16(bytes, i + 5))
      i += 2 + be16(bytes, i + 2)
    (0, 0)
  else: (0, 0)

method getTextDelegate*(self: AssetsBase, resourceId: string): string {.base.} = ""
proc getText*(self: AssetsBase, resourceId: string): string = self.getTextDelegate(resourceId)

method imageFromFile*(self: AssetsBase, filename: string, callback: proc(info: ImageInfo) {.closure.}) {.base.} =
  ## not embedded: treat it as a URL and let the browser load it
  loadImageUrl(filename, proc(w, h: int) =
    if w <= 0: callback(ImageInfo())
    else: callback(ImageInfo(data: newImageData(filename, w, h), width: w, height: h)))

method imageFromBytes*(self: AssetsBase, bytes: string, callback: proc(info: ImageInfo) {.closure.}) {.base.} =
  let mime = imageMime(bytes)
  if mime.len == 0:
    callback(ImageInfo())
    return
  let url = bytesToBlobUrl(bytes, mime)
  let (w, h) = imageSizeFromBytes(bytes, mime)
  if w > 0 and h > 0:
    callback(ImageInfo(data: newImageData(url, w, h), width: w, height: h))
  else:
    loadImageUrl(url, proc(w2, h2: int) =
      if w2 <= 0: callback(ImageInfo())
      else: callback(ImageInfo(data: newImageData(url, w2, h2), width: w2, height: h2)))

method imageToBytes*(self: AssetsBase, format: string, imageInfo: ImageInfo, callback: proc(bytes: string) {.closure.}) {.base.} =
  ## re-encode through a canvas (png / jpg); the browser decodes the source URL first
  if imageInfo.data.isNil:
    callback("")
    return
  let mime = cstring(if format.toLowerAscii() in ["jpg", "jpeg"]: "image/jpeg" else: "image/png")
  let url = cstring(ImageData(imageInfo.data).url)
  let cb = callback
  {.emit: """
  var im = new Image();
  im.onload = function() {
    var c = document.createElement('canvas'); c.width = im.naturalWidth; c.height = im.naturalHeight;
    c.getContext('2d').drawImage(im, 0, 0);
    c.toBlob(function(b) {
      if (!b) { `cb`([]); return; }
      b.arrayBuffer().then(function(buf) { `cb`(Array.from(new Uint8Array(buf))); });
    }, `mime`);
  };
  im.onerror = function() { `cb`([]); };
  im.src = `url`;
  """.}

var loadedFonts: seq[string]

proc isSystemFont(resourceId: string): bool =
  ## fonts we map onto installed system families instead of loading a file
  let fam = cssFamilyFor(resourceId)
  fam.startsWith("Arial,") or fam.startsWith("Consolas,") or fam.startsWith("Georgia,")

proc loadWebFont(family, url: string, weight: int = 400) =
  let fam = cstring(family)
  let u = cstring("url(\"" & url & "\")")
  let wt = cstring($weight)
  {.emit: """
  try {
    var ff = new FontFace(`fam`, `u`, { weight: `wt` });
    ff.load().then(function(f) { document.fonts.add(f); if (window.__nimuiWC) window.__nimuiWC.clear(); window.__nimuiMeasureFont = null; if (`onFontLoaded`) `onFontLoaded`(); }).catch(function() {});
  } catch (e) {}
  """.}

proc boldSiblingId(resourceId: string): string =
  ## "styles/default/Roboto-Regular.ttf" -> "styles/default/Roboto-Bold.ttf" ("" when the name has no Regular part)
  let i = resourceId.toLowerAscii().rfind("regular")
  if i < 0: "" else: resourceId[0 ..< i] & "Bold" & resourceId[i + 7 .. ^1]

proc loadFontFile(resourceId: string, data: FontData) =
  var b: cstring = "assets/"
  {.emit: "if (typeof window.nimuiAssetBase === 'string') `b` = window.nimuiAssetBase;".}
  let family = data.family.split(',')[0].strip(chars = {'"', ' '})
  let weight = if "bold" in resourceId.toLowerAscii(): 700 else: 400
  loadWebFont(family, $b & resourceId, weight)

method getFontInternal*(self: AssetsBase, resourceId: string, callback: proc(info: FontInfo) {.closure.}) {.base.} =
  let data = newFontData(resourceId)
  let ext = resourceId.toLowerAscii()
  if not isSystemFont(resourceId) and (ext.endsWith(".ttf") or ext.endsWith(".otf") or ext.endsWith(".woff") or ext.endsWith(".woff2")) and
     resourceId notin loadedFonts:
    loadedFonts.add resourceId
    loadFontFile(resourceId, data)
    # the toolkit's own fonts ship a Bold face next to the Regular one: register it under the same family (weight 700)
    let sib = boldSiblingId(resourceId)
    if sib.len > 0 and resourceId.startsWith("styles/") and sib notin loadedFonts:
      loadedFonts.add sib
      loadFontFile(sib, data)
  callback(FontInfo(name: resourceId, data: data))
