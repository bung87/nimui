## Backend font representation: a Pixie Typeface and its resource name.
import pixie

type
  FontData* = ref object of RootObj
    name*: string
    pointSize*: float
    typeface*: pixie.Typeface

proc newFontData*(name: string, tf: pixie.Typeface): FontData =
  FontData(name: name, pointSize: 14.0, typeface: tf)
