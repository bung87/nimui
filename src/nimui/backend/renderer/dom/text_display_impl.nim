## DOM implementation of TextDisplay: same measuring/wrapping algorithm as the pixie backend, but the
## glyph metrics come from the browser (canvas measureText) and the pixels from a real DOM text node.
import std/[options, strutils, math]
import ../../../core/component_base
import ../../../styles/style
import ../../text_base
import ./font_data
import ../../web/dom_util

const
  fontAscent = 1900.0        # Roboto (the default theme font), font units (unitsPerEm 2048): Kha treats `size` as
  fontDescent = 500.0        # ascent+descent in pixels, so the CSS em size is size * 2048 / (ascent + descent)
  fontEm = 2048.0

proc lineHeightFor*(size: float): float =
  ## Kravur line height: round(ascent*s) + round(descent*s), s = size / (ascent + descent)
  let s = size / (fontAscent + fontDescent)
  round(fontAscent * s) + round(fontDescent * s)

proc cssFont*(self: TextBase): string =
  ## CSS font shorthand for the current text style ("italic bold 14px Roboto, ...")
  let st = self.textStyleVal
  var parts: seq[string]
  if not st.isNil:
    if st.fontItalic.isSome and st.fontItalic.get(): parts.add "italic"
    if st.fontWeight.isSome: parts.add $int(st.fontWeight.get())
    elif st.fontBold.isSome and st.fontBold.get(): parts.add "bold"
  parts.add $round(self.implFontSize * fontEm / (fontAscent + fontDescent), 2) & "px"
  let fam = if not self.fontInfo.data.isNil: self.fontInfo.data.family else: cssFamilyFor("")
  parts.add fam
  parts.join(" ")

method validateStyle*(self: TextDisplay): bool =
  if self.textStyleVal.isNil: return false
  let st = self.textStyleVal
  self.implTextAlign = st.textAlign.get("")
  if st.fontSize.isSome and self.implFontSize != st.fontSize.get():
    self.implFontSize = st.fontSize.get()
    result = true
  if not self.fontInfo.data.isNil and self.fontInfo.data != self.implFont:
    self.implFont = self.fontInfo.data
    result = true
  let css = self.cssFont()
  if css != self.implFontCss:
    self.implFontCss = css
    result = true
  self.implColor = st.color.get(0)

method validateDisplay*(self: TextDisplay) =
  if self.widthVal == 0 and self.textWidthVal > 0: self.widthVal = self.textWidthVal
  if self.heightVal == 0 and self.textHeightVal > 0: self.heightVal = self.textHeightVal

proc wrapLines*(font, text: string, maxWidth: float): (seq[string], float) =
  ## the shared word-wrap algorithm (identical to the pixie backend); returns lines and widest line
  var lines: seq[string]
  var biggest = 0.0
  for rawLine in text.split('\n'):
    var line = rawLine
    var tw = textWidthPx(font, line)
    if tw > maxWidth:
      var words = line.split(' ')
      while words.len > 0:
        line = words[0]; words.delete(0)
        tw = textWidthPx(font, line)
        biggest = max(biggest, tw)
        var hasNext = words.len > 0
        var nextWord = if hasNext: words[0] else: ""
        if hasNext: words.delete(0)
        while hasNext:
          tw = textWidthPx(font, line & " " & nextWord)
          if tw > maxWidth: break
          biggest = max(biggest, tw)
          line &= " " & nextWord
          hasNext = words.len > 0
          nextWord = if hasNext: words[0] else: ""
          if hasNext: words.delete(0)
        lines.add line
        if hasNext: words.insert(nextWord, 0)
    else:
      biggest = max(biggest, tw)
      if line != "": lines.add line
  (lines, biggest)

method measureText*(self: TextDisplay) =
  if self.implFontCss.len == 0: self.implFontCss = self.cssFont()
  let font = self.implFontCss
  let fh = lineHeightFor(self.implFontSize)
  if self.textVal.len == 0:
    self.textWidthVal = 0
    self.textHeightVal = fh
    return
  if self.widthVal <= 0:
    self.lines = @[self.textVal]
    self.textWidthVal = textWidthPx(font, self.textVal)
    self.textHeightVal = fh
    return
  let (lines, biggest) = wrapLines(font, self.textVal, self.widthVal)
  self.lines = lines
  self.textWidthVal = round(biggest + 1)
  self.textHeightVal = round(fh * float(self.lines.len))
  if int(self.textWidthVal) mod 2 != 0: self.textWidthVal += 1
  if int(self.textHeightVal) mod 2 != 0: self.textHeightVal += 1
