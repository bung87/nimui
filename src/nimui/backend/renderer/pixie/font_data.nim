## Backend font representation: a Pixie Typeface and its resource name.
import pixie
when defined(nimuiHarfTtf):
  import harfnim

type
  FontData* = ref object of RootObj
    name*: string
    pointSize*: float
    typeface*: pixie.Typeface
    bold*: FontData          ## bold sibling (Foo-Regular.ttf -> Foo-Bold.ttf) when one is available
    when defined(nimuiHarfTtf):
      harfnimFace*: harfnim.ShaperFont   ## optional HarfNim shaper for TrueType faces (`-d:nimuiHarfTtf`)

proc pick*(fd: FontData, bold: bool): FontData =
  ## the face to draw with: the bold sibling for bold text when there is one
  if bold and not fd.isNil and not fd.bold.isNil: fd.bold else: fd

proc newFontData*(name: string, tf: pixie.Typeface): FontData =
  FontData(name: name, pointSize: 14.0, typeface: tf)
