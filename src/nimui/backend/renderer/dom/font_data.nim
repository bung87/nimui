## DOM backend font representation: a CSS font-family stack (the browser does the rasterisation).
import std/strutils
type
  FontData* = ref object of RootObj
    name*: string
    pointSize*: float
    family*: string

proc cssFamilyFor*(resourceName: string): string =
  ## map a font resource id ("styles/default/arial.ttf") to a CSS family stack
  var n = resourceName
  let slash = max(n.rfind('/'), n.rfind('\\'))
  if slash >= 0: n = n[slash + 1 .. ^1]
  let dot = n.rfind('.')
  if dot > 0: n = n[0 ..< dot]
  case n.toLowerAscii()
  of "roboto", "roboto-regular", "roboto-bold", "": "Roboto, \"Helvetica Neue\", Arial, Helvetica, \"Liberation Sans\", sans-serif"
  of "arial", "arial-bold", "arialbd", "helvetica": "Arial, \"Helvetica Neue\", Helvetica, \"Liberation Sans\", sans-serif"
  of "mono", "monospace", "courier", "consolas": "Consolas, \"Courier New\", \"DejaVu Sans Mono\", monospace"
  of "serif", "times", "georgia": "Georgia, \"Times New Roman\", serif"
  else: "\"" & n & "\", Arial, \"Helvetica Neue\", Helvetica, sans-serif"

proc newFontData*(name: string): FontData =
  FontData(name: name, pointSize: 14.0, family: cssFamilyFor(name))
