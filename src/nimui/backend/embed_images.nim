## Compile-time embedding of small images as data URIs (see registerInlineImages): `registerInlineImages(embedImages(dir, @["svg"], "icons/svg/"))`.
import std/[macros, os, strutils, base64]

proc mimeOf(ext: string): string =
  case ext.toLowerAscii()
  of "svg": "image/svg+xml"
  of "png": "image/png"
  of "jpg", "jpeg": "image/jpeg"
  of "gif": "image/gif"
  of "webp": "image/webp"
  else: "application/octet-stream"

macro embedImages*(dir: static string, exts: static seq[string], idPrefix: static string = "", maxBytes: static int = 24000): untyped =
  ## (resource id, data URI) for every file in `dir` with one of `exts` and at most `maxBytes` bytes
  var items = newNimNode(nnkBracket)
  var cond = ""
  for e in exts:
    if cond.len > 0: cond.add " -o "
    cond.add "-name '*." & e & "'"
  let listing = staticExec("find \"" & dir & "\" -type f \\( " & cond & " \\) | sort")
  for path in listing.splitLines():
    if path.len == 0: continue
    let data = staticRead(path)
    if data.len > maxBytes: continue
    let ext = path.splitFile().ext.strip(chars = {'.'})
    let uri = "data:" & mimeOf(ext) & ";base64," & encode(data)
    items.add(newTree(nnkTupleConstr, newLit(idPrefix & path.extractFilename()), newLit(uri)))
  result = newTree(nnkPrefix, ident"@", items)
