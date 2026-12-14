## Registry mapping CSS filter string identifiers to filter factories.

import std/tables
import ../filters/filter
import ../filters/blur
import ../filters/box_shadow
import ../filters/drop_shadow
import ../filters/grayscale
import ../filters/brightness
import ../filters/contrast
import ../filters/hue_rotate
import ../filters/invert
import ../filters/outline
import ../filters/saturate
import ../filters/tint

type
  FilterConstructor* = proc(): Filter {.closure.}

var gFilterRegistry = initTable[string, FilterConstructor]()

proc registerCssFilter*(name: string, ctor: FilterConstructor) =
  gFilterRegistry[name] = ctor

proc hasCssFilter*(name: string): bool =
  gFilterRegistry.hasKey(name)

proc getCssFilter*(name: string): FilterConstructor =
  gFilterRegistry.getOrDefault(name)

# Register default filters
registerCssFilter("blur", proc(): Filter = newBlur())
registerCssFilter("box-shadow", proc(): Filter = newBoxShadow())
registerCssFilter("drop-shadow", proc(): Filter = newDropShadow())
registerCssFilter("grayscale", proc(): Filter = newGrayscale())
registerCssFilter("brightness", proc(): Filter = newBrightness())
registerCssFilter("contrast", proc(): Filter = newContrast())
registerCssFilter("hue-rotate", proc(): Filter = newHueRotate())
registerCssFilter("invert", proc(): Filter = newInvert())
registerCssFilter("outline", proc(): Filter = newOutline())
registerCssFilter("saturate", proc(): Filter = newSaturate())
registerCssFilter("tint", proc(): Filter = newTint())
