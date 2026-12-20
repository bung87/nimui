## Styled spans for text inputs (syntax highlighting, search hits, ...). Positions are in characters (runes) of the
## text, 0-based; spans must not overlap. Colours are 0xRRGGBB, -1 = "unchanged".
type
  TextSpan* = object
    start*, len*: int
    color*: int            ## text colour
    background*: int       ## fill behind the run
    bold*: bool            ## needs a bold face (the DOM always has one; natively only when the font has a Bold sibling)

proc newSpan*(start, len: int, color = -1, background = -1, bold = false): TextSpan =
  TextSpan(start: start, len: len, color: color, background: background, bold: bold)
