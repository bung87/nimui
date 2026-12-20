## Pixie implementation of TextDisplay (port of kha TextDisplayImpl.hx).

import std/[options, strutils, math]
import pixie
import ../../../core/component_base
import ../../../styles/style
import ../../text_base
import ./font_data
import ./pixie_text

const toolkitScale = 1.0

proc fontFor(self: TextBase): pixie.Font =
  if self.implFont.isNil or self.implFont.typeface.isNil: return nil
  kravurFont(self.implFont.typeface, float(int(self.implFontSize)))

method validateStyle*(self: TextDisplay): bool =
  if self.textStyleVal.isNil: return false
  let st = self.textStyleVal
  self.implTextAlign = st.textAlign.get("")
  if st.fontSize.isSome and self.implFontSize != st.fontSize.get():
    self.implFontSize = st.fontSize.get() * toolkitScale
    result = true
  if not self.fontInfo.data.isNil:
    let face = self.fontInfo.data.pick(st.fontBold.get(false))
    if face != self.implFont:
      self.implFont = face
      result = true
  self.implColor = st.color.get(0)

method validateDisplay*(self: TextDisplay) =
  if self.widthVal == 0 and self.textWidthVal > 0: self.widthVal = self.textWidthVal
  if self.heightVal == 0 and self.textHeightVal > 0: self.heightVal = self.textHeightVal

method measureText*(self: TextDisplay) =
  let f = self.fontFor()
  let fh = if f.isNil: 0.0 else: fontHeight(f, float(int(self.implFontSize)))
  if self.textVal.len == 0 or f.isNil:
    self.textWidthVal = 0
    self.textHeightVal = fh
    return
  if not self.displayData.wordWrap:
    self.lines = self.textVal.split('\n')
    var widest = 0.0
    for line in self.lines: widest = max(widest, textWidthPx(f, line))
    self.textWidthVal = round(widest + 1)
    self.textHeightVal = round(fh * float(self.lines.len))
    if int(self.textWidthVal) mod 2 != 0: self.textWidthVal += 1
    if int(self.textHeightVal) mod 2 != 0: self.textHeightVal += 1
    return
  if self.widthVal <= 0:
    self.lines = @[self.textVal]
    self.textWidthVal = textWidthPx(f, self.textVal)
    self.textHeightVal = fh
    return
  let maxWidth = self.widthVal * toolkitScale
  self.lines = @[]
  var biggest = 0.0
  for rawLine in self.textVal.split('\n'):
    var line = rawLine
    var tw = textWidthPx(f, line)
    if tw > maxWidth:
      var words = line.split(' ')           # used as a deque: pop front / push front
      while words.len > 0:
        line = words[0]; words.delete(0)
        tw = textWidthPx(f, line)
        biggest = max(biggest, tw)
        var hasNext = words.len > 0
        var nextWord = if hasNext: words[0] else: ""
        if hasNext: words.delete(0)
        while hasNext:
          tw = textWidthPx(f, line & " " & nextWord)
          if tw > maxWidth: break
          biggest = max(biggest, tw)
          line &= " " & nextWord
          hasNext = words.len > 0
          nextWord = if hasNext: words[0] else: ""
          if hasNext: words.delete(0)
        self.lines.add line
        if hasNext: words.insert(nextWord, 0)
    else:
      biggest = max(biggest, tw)
      if line != "": self.lines.add line
  self.textWidthVal = biggest / toolkitScale
  self.textHeightVal = (fh * float(self.lines.len)) / toolkitScale
  self.textWidthVal = round(self.textWidthVal + 1)
  self.textHeightVal = round(self.textHeightVal)
  if int(self.textWidthVal) mod 2 != 0: self.textWidthVal += 1
  if int(self.textHeightVal) mod 2 != 0: self.textHeightVal += 1

proc pixieColor*(rgb: int, opacity: float = 1.0): pixie.Color =
  color(float32((rgb shr 16) and 0xFF) / 255, float32((rgb shr 8) and 0xFF) / 255,
        float32(rgb and 0xFF) / 255, float32(opacity))

type
  TextRenderCache = ref object of RootObj
    ## the text of a label rasterised once into a transparent image (re-shaping and re-filling the glyph outlines of every
    ## label on every frame was ~30% of the frame cost of an animated window). The sub-pixel position is part of the key,
    ## so the result is the same as drawing the glyphs directly (up to the 8-bit rounding of one extra composite).
    img: pixie.Image
    lines: seq[string]
    fontPtr: pointer
    fontSize: float
    color: int
    opacity: float
    align: string
    fx, fy: float32          # fractional part of the first line's origin
    widthVal, textWidthVal: float
    originX, originY: int    # image placement relative to floor(x), floor(y)

const textMargin = 4         # room for glyph overhang around the text box

proc renderDirect(self: TextDisplay, f: pixie.Font, target: pixie.Image, x, y: float, opacity: float) =
  f.paint = pixieColor(self.implColor, opacity)
  let fh = fontHeight(f, float(int(self.implFontSize)))
  var ty = y + self.topVal
  for line in self.lines:
    var tx = x
    case self.implTextAlign
    of "center": tx += ((self.widthVal - self.textWidthVal) * toolkitScale) / 2
    of "right": tx += (self.widthVal - self.textWidthVal) * toolkitScale
    else: tx += self.leftVal
    let arr = f.typeset(line, bounds = vec2(1e6'f32, float32(fh)), wrap = false)
    target.fillText(arr, translate(vec2(float32(tx), float32(ty))))
    ty += fh

method renderTo*(self: TextDisplay, target: pixie.Image, x, y: float, opacity: float = 1.0) =
  if self.lines.len == 0: return
  let f = self.fontFor()
  if f.isNil: return
  let fh = fontHeight(f, float(int(self.implFontSize)))
  let ox = floor(x).int; let oy = floor(y).int
  let fx = float32(x - float(ox)); let fy = float32(y - float(oy))
  var c = if self.renderCache.isNil: nil else: TextRenderCache(self.renderCache)
  let fresh = not c.isNil and c.img != nil and c.fontPtr == cast[pointer](self.implFont) and c.fontSize == self.implFontSize and
              c.color == self.implColor and c.opacity == opacity and c.align == self.implTextAlign and c.fx == fx and c.fy == fy and
              c.widthVal == self.widthVal and c.textWidthVal == self.textWidthVal and c.lines == self.lines
  if not fresh:
    if c.isNil:
      c = TextRenderCache()
      self.renderCache = c
    # image box: widest line + margins, all lines
    var maxW = 0.0
    for line in self.lines: maxW = max(maxW, textWidthPx(f, line))
    let w = int(ceil(max(maxW, (self.widthVal * toolkitScale))))  + 2 * textMargin + 2
    let h = int(ceil(fh * float(self.lines.len) + abs(self.topVal))) + 2 * textMargin + 2
    var iw = w + abs(int(self.leftVal)) + int(abs(self.widthVal - self.textWidthVal) * toolkitScale)
    if iw > 4096 or h > 4096:      # unusually large: draw directly (no cache)
      c.img = nil
      self.renderDirect(f, target, x, y, opacity)
      return
    c.img = newImage(iw, h)
    # draw with the origin at (textMargin + margin for negative offsets, textMargin)
    let shiftX = textMargin + max(0, -int(self.leftVal))
    let shiftY = textMargin + max(0, -int(self.topVal))
    c.originX = -shiftX; c.originY = -shiftY
    self.renderDirect(f, c.img, float(shiftX) + float(fx), float(shiftY) + float(fy), opacity)
    c.lines = self.lines; c.fontPtr = cast[pointer](self.implFont); c.fontSize = self.implFontSize
    c.color = self.implColor; c.opacity = opacity; c.align = self.implTextAlign; c.fx = fx; c.fy = fy
    c.widthVal = self.widthVal; c.textWidthVal = self.textWidthVal
  target.draw(c.img, translate(vec2(float32(ox + c.originX), float32(oy + c.originY))))
