## 32-bit packed color representation (ARGB), CSS names dictionary, and operations.

import std/[strutils, tables]

type
  Color* = distinct uint32

const
  NamedColors*: array[141, tuple[name: string, val: uint32]] = [
    ("mediumvioletred", 0xc71585'u32), ("deeppink", 0xff1493'u32),
    ("palevioletred", 0xdb7093'u32),   ("hotpink", 0xff69b4'u32),
    ("lightpink", 0xffb6c1'u32),       ("pink", 0xffc0cb'u32),
    ("darkred", 0x8b0000'u32),         ("red", 0xff0000'u32),
    ("firebrick", 0xb22222'u32),       ("crimson", 0xdc143c'u32),
    ("indianred", 0xcd5c5c'u32),       ("lightcoral", 0xf08080'u32),
    ("salmon", 0xfa8072'u32),          ("darksalmon", 0xe9967a'u32),
    ("lightsalmon", 0xffa07a'u32),     ("orangered", 0xff4500'u32),
    ("tomato", 0xff6347'u32),          ("darkorange", 0xff8c00'u32),
    ("coral", 0xff7f50'u32),           ("orange", 0xffa500'u32),
    ("darkkhaki", 0xbdb76b'u32),       ("gold", 0xffd700'u32),
    ("khaki", 0xf0e68c'u32),           ("peachpuff", 0xffdab9'u32),
    ("yellow", 0xffff00'u32),          ("palegoldenrod", 0xeee8aa'u32),
    ("moccasin", 0xffe4b5'u32),        ("papayawhip", 0xffefd5'u32),
    ("lightgoldenrodyellow", 0xfafad2'u32), ("lemonchiffon", 0xfffacd'u32),
    ("lightyellow", 0xffffe0'u32),     ("maroon", 0x800000'u32),
    ("brown", 0xa52a2a'u32),           ("saddlebrown", 0x8b4513'u32),
    ("sienna", 0xa0522d'u32),          ("chocolate", 0xd2691e'u32),
    ("darkgoldenrod", 0xb8860b'u32),   ("peru", 0xcd853f'u32),
    ("rosybrown", 0xbc8f8f'u32),       ("goldenrod", 0xdaa520'u32),
    ("sandybrown", 0xf4a460'u32),      ("tan", 0xd2b48c'u32),
    ("burlywood", 0xdeb887'u32),       ("wheat", 0xf5deb3'u32),
    ("navajowhite", 0xffdead'u32),     ("bisque", 0xffe4c4'u32),
    ("blanchedalmond", 0xffebcd'u32),  ("cornsilk", 0xfff8dc'u32),
    ("darkgreen", 0x006400'u32),       ("green", 0x008000'u32),
    ("darkolivegreen", 0x556b2f'u32),  ("forestgreen", 0x228b22'u32),
    ("seagreen", 0x2e8b57'u32),        ("olive", 0x808000'u32),
    ("olivedrab", 0x6b8e23'u32),       ("mediumseagreen", 0x3cb371'u32),
    ("limegreen", 0x32cd32'u32),       ("lime", 0x00ff00'u32),
    ("springgreen", 0x00ff7f'u32),     ("mediumspringgreen", 0x00fa9a'u32),
    ("darkseagreen", 0x8fbc8f'u32),    ("mediumaquamarine", 0x66cdaa'u32),
    ("yellowgreen", 0x9acd32'u32),     ("lawngreen", 0x7cfc00'u32),
    ("chartreuse", 0x7fff00'u32),      ("lightgreen", 0x90ee90'u32),
    ("greenyellow", 0xadff2f'u32),     ("palegreen", 0x98fb98'u32),
    ("teal", 0x008080'u32),            ("darkcyan", 0x008b8b'u32),
    ("lightseagreen", 0x20b2aa'u32),   ("cadetblue", 0x5f9ea0'u32),
    ("darkturquoise", 0x00ced1'u32),   ("mediumturquoise", 0x48d1cc'u32),
    ("turquoise", 0x40e0d0'u32),       ("aqua", 0x00ffff'u32),
    ("cyan", 0x00ffff'u32),            ("aquamarine", 0x7fffd4'u32),
    ("paleturquoise", 0xafeeee'u32),   ("lightcyan", 0xe0ffff'u32),
    ("navy", 0x000080'u32),            ("darkblue", 0x00008b'u32),
    ("mediumblue", 0x0000cd'u32),      ("blue", 0x0000ff'u32),
    ("midnightblue", 0x191970'u32),    ("royalblue", 0x4169e1'u32),
    ("steelblue", 0x4682b4'u32),       ("dodgerblue", 0x1e90ff'u32),
    ("deepskyblue", 0x00bfff'u32),     ("cornflowerblue", 0x6495ed'u32),
    ("skyblue", 0x87ceeb'u32),         ("lightskyblue", 0x87cefa'u32),
    ("lightsteelblue", 0xb0c4de'u32),  ("lightblue", 0xadd8e6'u32),
    ("powderblue", 0xb0e0e6'u32),      ("indigo", 0x4b0082'u32),
    ("purple", 0x800080'u32),          ("darkmagenta", 0x8b008b'u32),
    ("darkviolet", 0x9400d3'u32),      ("darkslateblue", 0x483d8b'u32),
    ("blueviolet", 0x8a2be2'u32),      ("darkorchid", 0x9932cc'u32),
    ("fuchsia", 0xff00ff'u32),         ("magenta", 0xff00ff'u32),
    ("slateblue", 0x6a5acd'u32),       ("mediumslateblue", 0x7b68ee'u32),
    ("mediumorchid", 0xba55d3'u32),    ("mediumpurple", 0x9370db'u32),
    ("orchid", 0xda70d6'u32),          ("violet", 0xee82ee'u32),
    ("plum", 0xdda0dd'u32),            ("thistle", 0xd8bfd8'u32),
    ("lavender", 0xe6e6fa'u32),        ("mistyrose", 0xffe4e1'u32),
    ("antiquewhite", 0xfaebd7'u32),    ("linen", 0xfaf0e6'u32),
    ("beige", 0xf5f5dc'u32),           ("whitesmoke", 0xf5f5f5'u32),
    ("lavenderblush", 0xfff0f5'u32),   ("oldlace", 0xfdf5e6'u32),
    ("aliceblue", 0xf0f8ff'u32),       ("seashell", 0xfff5ee'u32),
    ("ghostwhite", 0xf8f8ff'u32),      ("honeydew", 0xf0fff0'u32),
    ("floralwhite", 0xfffaf0'u32),     ("azure", 0xf0ffff'u32),
    ("mintcream", 0xf5fffa'u32),       ("snow", 0xfffafa'u32),
    ("ivory", 0xfffff0'u32),           ("white", 0xffffff'u32),
    ("black", 0x000000'u32),           ("darkslategray", 0x2f4f4f'u32),
    ("dimgray", 0x696969'u32),         ("slategray", 0x708090'u32),
    ("gray", 0x808080'u32),            ("grey", 0x808080'u32),
    ("lightslategray", 0x778899'u32),  ("darkgray", 0xa9a9a9'u32),
    ("silver", 0xc0c0c0'u32),          ("lightgray", 0xd3d3d3'u32),
    ("gainsboro", 0xdcdcdc'u32)
  ]

proc colorMap(): Table[string, uint32] =
  result = initTable[string, uint32](256)
  for pair in NamedColors:
    result[pair.name] = pair.val

let colorTable* = colorMap()

proc r*(c: Color): int {.inline.} = int((uint32(c) shr 16) and 0xFF'u32)
proc g*(c: Color): int {.inline.} = int((uint32(c) shr 8) and 0xFF'u32)
proc b*(c: Color): int {.inline.} = int(uint32(c) and 0xFF'u32)
proc a*(c: Color): int {.inline.} = int((uint32(c) shr 24) and 0xFF'u32)

proc fromComponents*(r, g, b: int, a: int = 255): Color {.inline.} =
  let cr = uint32(r and 0xFF) shl 16
  let cg = uint32(g and 0xFF) shl 8
  let cb = uint32(b and 0xFF)
  let ca = uint32(a and 0xFF) shl 24
  Color(ca or cr or cg or cb)

proc set*(c: var Color, r, g, b: int, a: int = 255): Color {.discardable.} =
  c = fromComponents(r, g, b, a)
  result = c

proc toInt*(c: Color): int {.inline.} =
  int(uint32(c) and 0x00FFFFFF'u32)

proc toUint32*(c: Color): uint32 {.inline.} =
  uint32(c)

proc toHex*(c: Color): string =
  "#" & toHex(c.r, 2) & toHex(c.g, 2) & toHex(c.b, 2)

proc isValidColor*(s: string): bool =
  if (s.startsWith("#") and (s.len == 7 or s.len == 4)) or
     (s.startsWith("0x") and s.len == 8):
    return true
  colorTable.hasKey(s.toLowerAscii())

proc parseHexValue(s: string): uint32 =
  var val: uint32 = 0
  for ch in s:
    val = val shl 4
    case ch
    of '0'..'9': val = val or uint32(ord(ch) - ord('0'))
    of 'a'..'f': val = val or uint32(ord(ch) - ord('a') + 10)
    of 'A'..'F': val = val or uint32(ord(ch) - ord('A') + 10)
    else: discard
  val

proc fromString*(s: string): Color =
  let clean = s.strip()
  if clean.startsWith("0x"):
    return Color(parseHexValue(clean[2 .. ^1]))
  elif clean.startsWith("#"):
    if clean.len == 4:
      let r = clean[1]
      let g = clean[2]
      let b = clean[3]
      let expanded = $r & $r & $g & $g & $b & $b
      return Color(parseHexValue(expanded))
    else:
      return Color(parseHexValue(clean[1 .. ^1]))

  let lower = clean.toLowerAscii()
  if colorTable.hasKey(lower):
    return Color(colorTable[lower])

  try:
    Color(parseUInt(clean))
  except ValueError:
    Color(0)

converter toColor*(val: int): Color {.inline.} = Color(uint32(val))
converter toColor*(val: uint32): Color {.inline.} = Color(val)

proc `==`*(a, b: Color): bool {.borrow.}
proc `$`*(c: Color): string {.inline.} = c.toHex()

proc `or`*(a, b: Color): Color {.inline.} =
  Color(uint32(a) or uint32(b))

proc `+`*(a, b: Color): Color {.inline.} =
  fromComponents(a.r + b.r, a.g + b.g, a.b + b.b, a.a + b.a)

proc `-`*(a, b: Color): Color {.inline.} =
  fromComponents(a.r - b.r, a.g - b.g, a.b - b.b, a.a - b.a)

proc `-`*(a: Color, b: float): Color {.inline.} =
  let bInt = int(b)
  fromComponents(a.r - bInt, a.g - bInt, a.b - bInt, a.a - bInt)

proc `*`*(a: Color, b: float): Color {.inline.} =
  fromComponents(int(float(a.r) * b), int(float(a.g) * b), int(float(a.b) * b), int(float(a.a) * b))
