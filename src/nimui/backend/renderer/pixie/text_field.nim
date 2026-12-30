## Text editor core: port of haxeui-kha `haxe/ui/backend/kha/TextField.hx`.
## No dependency on Component. Positions are (row, column) over `lines`; `lineStarts`
## keeps the absolute index of every line so wrapping at spaces / hard breaks / newlines
## maps consistently between index <-> (row, column).
## (The type is declared here so core/component_base can reference it.)

import std/[unicode, times, math, strutils]
import pixie
import ../../text_input_hooks
import ./pixie_text
when defined(nimuiHarfTtf):
  import harfnim
  import ./harfnim_text
import ../../../util/text_span

const
  KeyBackspace* = 8
  KeyTab* = 9
  KeyReturn* = 13
  KeyShift* = 16
  KeyControl* = 17
  KeyEnd* = 35
  KeyHome* = 36
  KeyLeft* = 37
  KeyUp* = 38
  KeyRight* = 39
  KeyDown* = 40
  KeyDelete* = 46
  KeyA* = 65
  KeyC* = 67
  KeyV* = 86
  KeyX* = 88
  KeyY* = 89
  KeyZ* = 90

type
  CharPosition* = object
    row*, column*: int

  CaretInfo* = object
    row*, column*: int
    visible*, force*: bool
    blinkStart*: float

  SelectionInfo* = object
    start*, finish*: CharPosition     # Haxe: start / end

  TextField* = ref object of RootObj
    id*: string
    left*, top*: float
    editable*: bool
    textColor*, backgroundColor*, selectedTextColor*, selectedBackgroundColor*: pixie.Color
    scrollTop*: int
    scrollLeft*: float
    textRunes*: seq[Rune]
    lines: seq[seq[Rune]]
    lineStarts: seq[int]
    widthVal, heightVal: float
    passwordVal, multilineVal, wordWrapVal, autoHeightVal, readOnlyVal: bool
    typeface*: Typeface
    boldTypeface*: Typeface            ## optional bold face (bold spans); width metrics stay those of the regular face
    when defined(nimuiHarfTtf):
      harfShaper: harfnim.ShaperFont
      harfBoldShaper: harfnim.ShaperFont
    spans*: seq[TextSpan]              ## styled runs (see util/text_span), positions are text indices
    fontSizeVal: int
    pfont: pixie.Font
    pfontBold: pixie.Font
    selection: SelectionInfo
    caret: CaretInfo
    mouseDown: bool
    mouseDownPos: CharPosition
    shift, ctrl: bool
    active: bool
    lastRenderStamp*: float
    textChangedCbs*: seq[proc(text: string) {.closure.}]
    caretMovedCbs*: seq[proc() {.closure.}]
    undoStack, redoStack: seq[(string, int)]   # (text, caret) snapshots, see `text=` / undo / redo
    inHistory: bool

var
  currentFocus*: TextField = nil
  allFields: seq[TextField]

# ------------------------------------------------------------------ font helpers
proc useHarf(self: TextField): bool {.inline.} =
  when defined(nimuiHarfTtf):
    not self.harfShaper.isNil
  else:
    false

proc hasFont*(self: TextField): bool =
  when defined(nimuiHarfTtf):
    if not self.harfShaper.isNil: return true
  result = not self.pfont.isNil

proc fontHeight*(self: TextField): float =
  when defined(nimuiHarfTtf):
    if not self.harfShaper.isNil:
      return harfnimFontHeightPx(self.harfShaper, float(self.fontSizeVal))
  if self.pfont.isNil: 0.0 else: float(fontHeightPx(self.typeface, float(self.fontSizeVal)))

proc charAdvance(self: TextField, r: Rune): float =
  when defined(nimuiHarfTtf):
    if not self.harfShaper.isNil:
      return harfnimRuneAdvancePx(self.harfShaper, float(self.fontSizeVal), r)
  float(self.typeface.getAdvance(r) * self.pfont.scale)

proc widthOfCharacters*(self: TextField, line: seq[Rune], start, len: int): float =
  ## Kha Font.widthOfCharacters: sum of advances of line[start ..< start+len]
  if not self.hasFont(): return 0
  let e = min(line.len, start + len)
  var i = max(0, start)
  while i < e:
    result += self.charAdvance(line[i])
    inc i

proc runesToString(r: openArray[Rune]): string =
  for x in r: result.add x.toUTF8

proc rebuildFont(self: TextField) =
  when defined(nimuiHarfTtf):
    if not self.harfShaper.isNil:
      self.pfont = nil
      self.pfontBold = nil
      return
  if self.typeface.isNil: self.pfont = nil
  else: self.pfont = kravurFont(self.typeface, float(self.fontSizeVal))
  self.pfontBold = if self.boldTypeface.isNil: nil else: kravurFont(self.boldTypeface, float(self.fontSizeVal))

when defined(nimuiHarfTtf):
  proc `harfFont=`*(self: TextField, sh: harfnim.ShaperFont)
  proc `harfBoldFont=`*(self: TextField, sh: harfnim.ShaperFont)

proc `boldFont=`*(self: TextField, tf: Typeface) =
  when defined(nimuiHarfTtf):
    if not self.harfShaper.isNil:
      self.harfBoldShaper = self.harfShaper
      return
  if tf == self.boldTypeface: return
  self.boldTypeface = tf; self.rebuildFont()

# ------------------------------------------------------------------ forward decls
proc recalc(self: TextField)
proc scrollToCaret*(self: TextField)

when defined(nimuiHarfTtf):
  proc `harfFont=`*(self: TextField, sh: harfnim.ShaperFont) =
    self.harfShaper = sh
    self.pfont = nil
    self.typeface = nil
    self.harfBoldShaper = sh
    self.rebuildFont(); self.recalc()

  proc `harfBoldFont=`*(self: TextField, sh: harfnim.ShaperFont) =
    self.harfBoldShaper = sh

proc notifyTextChanged(self: TextField) =
  let s = $self.textRunes.runesToString()
  for cb in self.textChangedCbs: cb(s)

proc notifyCaretMoved(self: TextField) =
  for cb in self.caretMovedCbs: cb()

# ------------------------------------------------------------------ properties
proc newTextField*(): TextField =
  result = TextField(
    editable: true,
    textColor: color(0, 0, 0, 1), backgroundColor: color(1, 1, 1, 1),
    selectedTextColor: color(1, 1, 1, 1),
    selectedBackgroundColor: color(float32(0x33) / 255, float32(0x90) / 255, 1, 1),
    widthVal: 200, heightVal: 100, fontSizeVal: 14,
    multilineVal: true, wordWrapVal: true)
  result.selection = SelectionInfo(start: CharPosition(row: -1, column: -1), finish: CharPosition(row: -1, column: -1))
  result.caret = CaretInfo(row: -1, column: -1)
  allFields.add result
  result.recalc()

proc destroy*(self: TextField) =
  let i = allFields.find(self)
  if i >= 0: allFields.delete(i)
  if currentFocus == self: currentFocus = nil
  self.textChangedCbs = @[]
  self.caretMovedCbs = @[]

proc isActive*(self: TextField): bool = currentFocus == self

proc text*(self: TextField): string = self.textRunes.runesToString()

proc resetSelection*(self: TextField) =
  self.selection.start = CharPosition(row: -1, column: -1)
  self.selection.finish = CharPosition(row: -1, column: -1)

proc hasSelection*(self: TextField): bool =
  self.selection.start.row > -1 and self.selection.start.column > -1 and
  self.selection.finish.row > -1 and self.selection.finish.column > -1

proc width*(self: TextField): float = self.widthVal
proc `width=`*(self: TextField, v: float) =
  if v == self.widthVal: return
  self.widthVal = v; self.recalc()
proc height*(self: TextField): float = self.heightVal
proc `height=`*(self: TextField, v: float) =
  if v == self.heightVal: return
  self.heightVal = v; self.recalc()

proc readOnly*(self: TextField): bool = self.readOnlyVal
proc `readOnly=`*(self: TextField, v: bool) = self.readOnlyVal = v
proc password*(self: TextField): bool = self.passwordVal
proc `password=`*(self: TextField, v: bool) =
  if v == self.passwordVal: return
  self.passwordVal = v; self.recalc()

proc fontSize*(self: TextField): int = self.fontSizeVal
proc `fontSize=`*(self: TextField, v: int) =
  if v == self.fontSizeVal: return
  self.fontSizeVal = v; self.rebuildFont(); self.recalc()

proc `font=`*(self: TextField, tf: Typeface) =
  when defined(nimuiHarfTtf):
    if not self.harfShaper.isNil:
      self.harfShaper = default(harfnim.ShaperFont)
      self.harfBoldShaper = default(harfnim.ShaperFont)
  if tf == self.typeface: return
  self.typeface = tf; self.rebuildFont(); self.recalc()

proc multiline*(self: TextField): bool = self.multilineVal
proc `multiline=`*(self: TextField, v: bool) =
  if v == self.multilineVal: return
  self.multilineVal = v; self.recalc()

proc wordWrap*(self: TextField): bool = self.wordWrapVal
proc `wordWrap=`*(self: TextField, v: bool) =
  if v == self.wordWrapVal: return
  self.wordWrapVal = v; self.recalc()

proc autoHeight*(self: TextField): bool = self.autoHeightVal
proc `autoHeight=`*(self: TextField, v: bool) =
  if v == self.autoHeightVal: return
  self.autoHeightVal = v; self.recalc()

proc numLines*(self: TextField): int = self.lines.len

proc maxVisibleLines*(self: TextField): int =
  let fh = self.fontHeight()
  if fh <= 0: return 0
  int(round(self.heightVal / fh))

proc requiredWidth*(self: TextField): float =
  for line in self.lines:
    let w = self.widthOfCharacters(line, 0, line.len)
    if w > result: result = w

proc requiredHeight*(self: TextField): float =
  float(self.lines.len) * self.fontHeight()

# ------------------------------------------------------------------ index <-> position
proc lineAt(self: TextField, row: int): seq[Rune] =
  if row >= 0 and row < self.lines.len: self.lines[row] else: @[]

proc posToIndex*(self: TextField, pos: CharPosition): int =
  if self.lines.len == 0: return 0
  let row = clamp(pos.row, 0, self.lines.len - 1)
  let col = clamp(pos.column, 0, self.lines[row].len)
  self.lineStarts[row] + col

proc indexToPos*(self: TextField, index: int): CharPosition =
  if self.lines.len == 0: return CharPosition(row: 0, column: 0)
  for row in 0 ..< self.lines.len:
    let st = self.lineStarts[row]
    if index <= st + self.lines[row].len:
      return CharPosition(row: row, column: max(0, index - st))
  let last = self.lines.len - 1
  CharPosition(row: last, column: self.lines[last].len)

proc caretPosition*(self: TextField): int = self.posToIndex(CharPosition(row: self.caret.row, column: self.caret.column))
proc `caretPosition=`*(self: TextField, value: int) =
  let pos = self.indexToPos(value)
  self.caret.row = pos.row
  self.caret.column = pos.column
  self.scrollToCaret()

proc selectionStart*(self: TextField): int = self.posToIndex(self.selection.start)
proc selectionEnd*(self: TextField): int = self.posToIndex(self.selection.finish)

proc setSelection*(self: TextField, startIdx, endIdx: int) =
  let a = self.indexToPos(min(startIdx, endIdx))
  let b = self.indexToPos(max(startIdx, endIdx))
  self.selection.start = a
  self.selection.finish = b

# ------------------------------------------------------------------ layout of lines
proc splitLines(self: TextField) =
  self.lines = @[]
  self.lineStarts = @[]
  if not self.hasFont(): return
  let n = self.textRunes.len
  proc slice(self: TextField, a, b: int): seq[Rune] =
    if b <= a: @[] else: self.textRunes[a ..< b]
  proc push(self: TextField, a, b: int) =
    self.lines.add self.slice(a, b)
    self.lineStarts.add a
  if not self.multilineVal:
    var runes: seq[Rune]
    for r in self.textRunes:
      if r == Rune(10) or r == Rune(13): continue
      runes.add(if self.passwordVal: Rune('*') else: r)
    self.lines.add runes
    self.lineStarts.add 0
  elif not self.wordWrapVal:
    var start = 0
    for i in 0 ..< n:
      if self.textRunes[i] == Rune(10):
        self.push(start, i); start = i + 1
    self.push(start, n)
  else:
    var totalWidth = 0.0
    var spaceIndex = -1
    var start = 0
    for i in 0 ..< n:
      let c = self.textRunes[i]
      if c == Rune(32): spaceIndex = i
      elif c == Rune(10):
        self.push(start, i); start = i + 1; totalWidth = 0; spaceIndex = -1
        continue
      let cw = self.charAdvance(c)
      if totalWidth + cw > self.widthVal and i > start:
        if spaceIndex >= start:
          self.push(start, spaceIndex)
          start = spaceIndex + 1
        else:
          self.push(start, i)
          start = i
        spaceIndex = if c == Rune(32): i else: -1
        var remW = 0.0
        for k in start .. i: remW += self.charAdvance(self.textRunes[k])
        totalWidth = remW
      else:
        totalWidth += cw
    self.push(start, n)

proc recalc(self: TextField) =
  self.splitLines()
  if self.autoHeightVal and self.hasFont():
    self.height = self.requiredHeight()

proc `text=`*(self: TextField, value: string) =
  var v = value.replace("\r\n", "\n").replace('\r', '\n')
  let runes = v.toRunes
  if runes == self.textRunes: return
  if not self.inHistory:                       # every change is an undo step (capped); a new edit drops the redo history
    self.undoStack.add((self.textRunes.runesToString(), self.caretPosition()))
    if self.undoStack.len > 200: self.undoStack.delete(0)
    self.redoStack.setLen(0)
  self.textRunes = runes
  if runes.len == 0:
    if self.isActive:
      self.caret.row = 0; self.caret.column = 0
    else:
      self.caret.row = -1; self.caret.column = -1
    self.resetSelection()
  self.recalc()
  self.notifyTextChanged()

proc selectAll*(self: TextField) =
  if self.lines.len == 0: return
  self.selection.start = CharPosition(row: 0, column: 0)
  let last = self.lines.len - 1
  self.caret.row = last
  self.caret.column = self.lines[last].len
  self.selection.finish = CharPosition(row: last, column: self.lines[last].len)
  self.scrollToCaret()
  self.notifyCaretMoved()

proc canUndo*(self: TextField): bool = self.undoStack.len > 0 and not self.readOnlyVal
proc canRedo*(self: TextField): bool = self.redoStack.len > 0 and not self.readOnlyVal

proc restore(self: TextField, snap: (string, int)) =
  self.inHistory = true
  self.`text=`(snap[0])
  self.inHistory = false
  self.resetSelection()
  self.`caretPosition=`(min(snap[1], self.textRunes.len))
  self.notifyCaretMoved()

proc undo*(self: TextField) =
  if not self.canUndo(): return
  self.redoStack.add((self.textRunes.runesToString(), self.caretPosition()))
  self.restore(self.undoStack.pop())

proc redo*(self: TextField) =
  if not self.canRedo(): return
  self.undoStack.add((self.textRunes.runesToString(), self.caretPosition()))
  self.restore(self.redoStack.pop())

proc clearHistory*(self: TextField) =
  self.undoStack.setLen(0); self.redoStack.setLen(0)

# ------------------------------------------------------------------ caret geometry
proc caretWidth(self: TextField): float = 1
proc caretHeight(self: TextField): float = self.fontHeight()
proc caretLeft(self: TextField): float =
  let xpos = self.left - self.scrollLeft
  if self.caret.row < 0 or self.caret.row >= self.lines.len: return xpos
  xpos + self.widthOfCharacters(self.lines[self.caret.row], 0, self.caret.column)
proc caretTop(self: TextField): float =
  self.top + float(self.caret.row - self.scrollTop) * self.fontHeight()

proc ensureRowVisible(self: TextField, row: int) =
  let mv = self.maxVisibleLines()
  if row >= self.scrollTop and row <= self.scrollTop + mv - 1: return
  if row < self.scrollTop + mv: self.scrollTop = row
  else: self.scrollTop = row - mv + 1

proc scrollToCaret*(self: TextField) =
  if not self.hasFont() or self.caret.row < 0: return
  self.ensureRowVisible(self.caret.row)
  if self.lines.len < self.maxVisibleLines(): self.scrollTop = 0
  if self.scrollTop < 0: self.scrollTop = 0
  let line = self.lineAt(self.caret.row)
  let lineW = self.widthOfCharacters(line, 0, line.len)
  let cl = self.caretLeft()
  if cl - self.left > self.widthVal:
    self.scrollLeft += cl - self.left - self.widthVal + 50
    if self.scrollLeft + self.widthVal > lineW:
      self.scrollLeft = lineW - self.widthVal + self.caretWidth()
      if self.scrollLeft < 0: self.scrollLeft = 0
  elif cl - self.left < 0:
    self.scrollLeft += (cl - self.left) - 50
    if self.scrollLeft < 0 or lineW <= self.widthVal: self.scrollLeft = 0
  self.notifyCaretMoved()

# ------------------------------------------------------------------ editing primitives
proc insertText*(self: TextField, s: string) =
  if self.readOnlyVal: return
  var a = self.caret
  var sa = CharPosition(row: a.row, column: a.column)
  var sb = sa
  if self.selection.start.row != -1 and self.selection.start.column != -1: sa = self.selection.start
  if self.selection.finish.row != -1 and self.selection.finish.column != -1: sb = self.selection.finish
  var startIndex = self.posToIndex(sa)
  var endIndex = self.posToIndex(sb)
  if startIndex > endIndex: swap(startIndex, endIndex)
  let ins = s.replace("\r\n", "\n").replace('\r', '\n').toRunes
  var newText = self.textRunes[0 ..< startIndex] & ins
  if endIndex < self.textRunes.len: newText &= self.textRunes[endIndex ..< self.textRunes.len]
  self.`text=`(newText.runesToString())
  let target = startIndex + ins.len
  self.`caretPosition=`(target)
  self.notifyCaretMoved()
  self.resetSelection()

proc deleteChars(self: TextField, count: int, fromPos: CharPosition, moveCaret = true) =
  let fromIndex = self.posToIndex(fromPos)
  let toIndex = fromIndex + count
  var startIndex = min(fromIndex, toIndex)
  var endIndex = max(fromIndex, toIndex)
  startIndex = max(0, startIndex)
  endIndex = min(endIndex, self.textRunes.len)
  if startIndex >= endIndex: return
  var newText = self.textRunes[0 ..< startIndex]
  if endIndex < self.textRunes.len: newText &= self.textRunes[endIndex ..< self.textRunes.len]
  self.`text=`(newText.runesToString())
  if moveCaret: self.`caretPosition=`(startIndex)

proc deleteCharsFromCaret(self: TextField, count = 1, moveCaret = true) =
  self.deleteChars(count, CharPosition(row: self.caret.row, column: self.caret.column), moveCaret)

proc selectedText*(self: TextField): string =
  if not self.hasSelection(): return ""
  var a = self.selectionStart()
  var b = self.selectionEnd()
  if a > b: swap(a, b)
  b = min(b, self.textRunes.len)
  if a >= b: return ""
  self.textRunes[a ..< b].runesToString()

# ------------------------------------------------------------------ keyboard
proc moveCaretRight(self: TextField) =
  if self.caret.row >= self.lines.len: return
  if self.caret.column < self.lines[self.caret.row].len: inc self.caret.column
  elif self.caret.row < self.lines.len - 1:
    self.caret.column = 0; inc self.caret.row

proc moveCaretLeft(self: TextField) =
  if self.caret.column > 0: dec self.caret.column
  elif self.caret.row > 0:
    dec self.caret.row
    self.caret.column = self.lines[self.caret.row].len

proc handleNegativeSelection(self: TextField) =
  if self.caretPosition() <= self.selectionStart():
    self.selection.start = CharPosition(row: self.caret.row, column: self.caret.column)
  else:
    self.selection.finish = CharPosition(row: self.caret.row, column: self.caret.column)

proc handlePositiveSelection(self: TextField) =
  if self.caretPosition() >= self.selectionEnd():
    self.selection.finish = CharPosition(row: self.caret.row, column: self.caret.column)
  else:
    self.selection.start = CharPosition(row: self.caret.row, column: self.caret.column)

proc charAtIndex(self: TextField, i: int): int =
  if i >= 0 and i < self.textRunes.len: int(self.textRunes[i]) else: -1

proc caretIdx(self: TextField): int = self.caretPosition()
proc caretAtStart(self: TextField): bool = self.caret.column <= 0 and self.caret.row <= 0

proc findClosestColumn(self: TextField, row, offset: int): int =
  result = self.caret.column
  let l = self.lineAt(row + offset)
  if result > l.len: result = l.len

proc performKeyOperation*(self: TextField, code: int) =
  if self.caret.row < 0:       # no caret yet: place at end like a fresh focus
    self.caret.row = 0; self.caret.column = 0
  let orig = self.caret
  case code
  of KeyReturn:
    if self.multilineVal: self.insertText("\n")
  of KeyLeft:
    self.moveCaretLeft()
    if self.ctrl:
      while not self.caretAtStart() and self.charAtIndex(self.caretIdx() - 1) == 32: self.moveCaretLeft()
      while not self.caretAtStart() and self.charAtIndex(self.caretIdx() - 1) != 32: self.moveCaretLeft()
    self.scrollToCaret()
    if self.shift: self.handleNegativeSelection() else: self.resetSelection()
  of KeyRight:
    self.moveCaretRight()
    if self.ctrl:
      while self.caret.row < self.lines.len and self.caret.column < self.lines[self.caret.row].len and
            self.charAtIndex(self.caretIdx()) != 32: self.moveCaretRight()
      while self.caret.row < self.lines.len and self.caret.column < self.lines[self.caret.row].len and
            self.charAtIndex(self.caretIdx()) == 32: self.moveCaretRight()
    self.scrollToCaret()
    if self.shift: self.handlePositiveSelection() else: self.resetSelection()
  of KeyUp:
    if self.caret.row > 0:
      self.caret.column = self.findClosestColumn(self.caret.row, -1)
      dec self.caret.row
    self.scrollToCaret()
    if self.shift: self.handleNegativeSelection() else: self.resetSelection()
  of KeyDown:
    if self.caret.row < self.lines.len - 1:
      self.caret.column = self.findClosestColumn(self.caret.row, 1)
      inc self.caret.row
    self.scrollToCaret()
    if self.shift: self.handlePositiveSelection() else: self.resetSelection()
  of KeyBackspace:
    if self.readOnlyVal: return
    if self.textRunes.len > 0:
      if self.hasSelection():
        self.insertText("")
      elif self.ctrl:
        let ci = self.caretIdx()
        var disp = 0
        while ci + disp > 0 and self.charAtIndex(ci + disp - 1) == 32: dec disp
        while ci + disp > 0 and self.charAtIndex(ci + disp - 1) != 32: dec disp
        self.deleteCharsFromCaret(disp)
        self.scrollToCaret()
      else:
        self.deleteCharsFromCaret(-1)
  of KeyDelete:
    if self.readOnlyVal: return
    if self.textRunes.len > 0:
      if self.hasSelection():
        self.insertText("")
      elif self.ctrl:
        let ci = self.caretIdx()
        var disp = 0
        while ci + disp < self.textRunes.len and self.charAtIndex(ci + disp) != 32: inc disp
        while ci + disp < self.textRunes.len and self.charAtIndex(ci + disp) == 32: inc disp
        self.deleteCharsFromCaret(disp, false)
        self.`caretPosition=`(ci)
      else:
        self.deleteCharsFromCaret(1, false)
  of KeyHome:
    self.scrollLeft = 0
    self.caret.column = 0
    self.scrollToCaret()
    if self.shift: self.handleNegativeSelection() else: self.resetSelection()
  of KeyEnd:
    let line = self.lineAt(self.caret.row)
    self.scrollLeft = self.widthOfCharacters(line, 0, line.len) - self.widthVal + self.caretWidth()
    if self.scrollLeft < 0: self.scrollLeft = 0
    self.caret.column = line.len
    self.scrollToCaret()
    if self.shift: self.handlePositiveSelection() else: self.resetSelection()
  of KeyA:
    if self.ctrl and self.lines.len > 0:
      self.selection.start = CharPosition(row: 0, column: 0)
      let last = self.lines.len - 1
      self.caret.row = last
      self.caret.column = self.lines[last].len
      self.selection.finish = CharPosition(row: last, column: self.lines[last].len)
      self.scrollToCaret()
  else: discard
  if self.caret.row != orig.row or self.caret.column != orig.column:
    self.notifyCaretMoved()

proc blinkReset(self: TextField) =
  self.caret.blinkStart = epochTime()

proc keyDown*(self: TextField, code: int, shift, ctrl: bool) =
  if not self.isActive: return
  if code == KeyReturn and not self.multilineVal: return
  self.shift = shift
  self.ctrl = ctrl
  if code == KeyShift:
    if not self.hasSelection():
      let p = CharPosition(row: self.caret.row, column: self.caret.column)
      self.selection.start = p; self.selection.finish = p
    self.shift = true
  elif code == KeyControl:
    self.ctrl = true
  self.caret.force = true
  self.blinkReset()
  # clipboard shortcuts (Kha gets them through System.notifyOnCutCopyPaste)
  if ctrl and not shift or (ctrl and shift):
    case code
    of KeyZ:
      if shift: self.redo() else: self.undo()
      return
    of KeyY:
      self.redo()
      return
    of KeyC:
      if not self.passwordVal and self.hasSelection(): setClipboard(self.selectedText())
      return
    of KeyX:
      if not self.passwordVal and self.hasSelection():
        setClipboard(self.selectedText())
        self.insertText("")
      return
    of KeyV:
      let t = getClipboard()
      if t.len > 0:
        self.insertText(if self.multilineVal: t else: t.replace("\n", "").replace("\r", ""))
      return
    else: discard
  self.performKeyOperation(code)

proc keyUp*(self: TextField, code: int) =
  if not self.isActive: return
  if code == KeyShift: self.shift = false
  elif code == KeyControl: self.ctrl = false
  self.caret.force = false
  self.blinkReset()

proc keyPress*(self: TextField, character: string) =
  if not self.isActive or character.len == 0: return
  var s = character
  if not self.multilineVal: s = s.replace("\n", "").replace("\r", "")
  if s.len == 0: return
  self.insertText(s)
  self.caret.force = false
  self.blinkReset()

# ------------------------------------------------------------------ mouse
proc inBounds(self: TextField, x, y: float): bool =
  x >= self.left and y >= self.top and x <= self.left + self.widthVal and y <= self.top + self.heightVal

proc coordsToPos(self: TextField, localX, localY: float): (bool, CharPosition) =
  let fh = self.fontHeight()
  if fh <= 0 or self.lines.len == 0: return (false, CharPosition())
  var pos = CharPosition()
  pos.row = self.scrollTop + int(localY / fh)
  if pos.row > self.lines.len - 1: pos.row = self.lines.len - 1
  if pos.row < 0: pos.row = 0
  let line = self.lines[pos.row]
  var totalWidth = 0.0
  var inText = false
  for i in 0 ..< line.len:
    let cw = self.charAdvance(line[i])
    if totalWidth + cw > localX:
      pos.column = i
      if localX - totalWidth > cw * 0.6: inc pos.column
      inText = true
      break
    else: totalWidth += cw
  if not inText: pos.column = line.len
  (true, pos)

proc onFocus*(self: TextField) =
  if currentFocus != nil and currentFocus != self: currentFocus.active = false
  currentFocus = self
  self.active = true
  self.caret.visible = true
  self.blinkReset()

proc onBlur*(self: TextField) =
  if currentFocus == self: currentFocus = nil
  self.active = false
  self.caret.visible = false
  self.caret.force = false
  self.resetSelection()

proc focus*(self: TextField) = self.onFocus()
proc blur*(self: TextField) = self.onBlur()

proc mouseDownAt*(self: TextField, x, y: float) =
  if not self.hasFont() or not self.inBounds(x, y): return
  let localX = x - self.left + self.scrollLeft
  let localY = y - self.top
  self.resetSelection()
  let (ok, pos) = self.coordsToPos(localX, localY)
  if ok:
    self.caret.row = pos.row
    self.caret.column = pos.column
    self.scrollToCaret()
    if currentFocus != nil: currentFocus.onFocus()
    self.mouseDown = true
    self.mouseDownPos = pos
  else:
    self.mouseDown = false

proc mouseUpAt*(self: TextField) = self.mouseDown = false

proc mouseMoveTo*(self: TextField, x, yIn: float) =
  if not self.hasFont() or not self.mouseDown or not self.isActive: return
  var y = yIn
  if not self.inBounds(x, y):
    if y < self.top and self.scrollTop == 0: y = self.top
    elif y > self.top + self.heightVal: y = self.top + self.heightVal
  let (ok, pos) = self.coordsToPos(x - self.left + self.scrollLeft, y - self.top)
  if not ok: return
  let startIndex = self.posToIndex(self.mouseDownPos)
  let endIndex = self.posToIndex(pos)
  if endIndex > startIndex:
    self.selection.start = self.mouseDownPos
    self.selection.finish = pos
  else:
    self.selection.start = pos
    self.selection.finish = self.mouseDownPos
  self.caret.row = pos.row
  self.caret.column = pos.column
  self.scrollToCaret()

# ---- global entry points (called by the SDL input layer) -------------------------
proc textFieldKeyDown*(code: int, shift, ctrl: bool) =
  if currentFocus != nil: currentFocus.keyDown(code, shift, ctrl)
proc textFieldKeyUp*(code: int) =
  if currentFocus != nil: currentFocus.keyUp(code)
proc textFieldTextInput*(text: string) =
  if currentFocus != nil: currentFocus.keyPress(text)
proc textFieldMouseDown*(x, y: float) =
  for f in allFields: f.mouseDownAt(x, y)
proc textFieldMouseUp*() =
  for f in allFields: f.mouseUpAt()
proc textFieldMouseMove*(x, y: float) =
  if currentFocus != nil: currentFocus.mouseMoveTo(x, y)

# ------------------------------------------------------------------ render
proc caretVisible(self: TextField): bool =
  if self.caret.force: return true
  if not self.isActive: return false
  let t = epochTime() - self.caret.blinkStart
  (int(t / 0.4) mod 2) == 0

proc fillRectF(img: pixie.Image, x, y, w, h: float, c: pixie.Color) =
  if w <= 0 or h <= 0 or c.a <= 0: return
  let x0 = int(round(x)); let y0 = int(round(y))
  let x1 = int(round(x + w)); let y1 = int(round(y + h))
  if x1 <= x0 or y1 <= y0: return
  var p = newPath()
  p.rect(float32(x0), float32(y0), float32(x1 - x0), float32(y1 - y0))
  img.fillPath(p, c)

proc withAlpha(c: pixie.Color, a: float): pixie.Color =
  color(c.r, c.g, c.b, c.a * float32(a))

proc drawChars(self: TextField, img: pixie.Image, line: seq[Rune], start, len: int,
               x, y: float, c: pixie.Color, bold = false) =
  if len <= 0 or start >= line.len: return
  let e = min(line.len, start + len)
  let s = runesToString(line[start ..< e])
  if s.len == 0: return
  when defined(nimuiHarfTtf):
    if self.useHarf():
      let sh = if bold and not self.harfBoldShaper.isNil: self.harfBoldShaper else: self.harfShaper
      harfnimDrawLineToImage(img, sh, float(self.fontSizeVal), s, float32(x), float32(y), c)
      return
  if self.pfont.isNil: return
  let f = if bold and not self.pfontBold.isNil: self.pfontBold else: self.pfont
  f.paint = c
  let arr = f.typeset(s, bounds = vec2(1e6'f32, float32(self.fontHeight())), wrap = false)
  img.fillText(arr, translate(vec2(float32(x), float32(y))))

proc spanColor(rgb: int, a: float): pixie.Color =
  color(float32((rgb shr 16) and 0xFF) / 255, float32((rgb shr 8) and 0xFF) / 255, float32(rgb and 0xFF) / 255, float32(a))

proc drawStyled(self: TextField, img: pixie.Image, line: seq[Rune], row, start, len: int,
                x, y: float, tc: pixie.Color, opacity: float) =
  ## drawChars for the normal (unselected) text: with styled spans the run is split where the spans change
  if self.spans.len == 0 or row >= self.lineStarts.len:
    self.drawChars(img, line, start, len, x, y, tc); return
  let ls = self.lineStarts[row]
  let e = min(line.len, start + len)
  var col = start
  var xpos = x
  # first span that ends after the start of the run (spans are sorted and disjoint)
  var lo = 0; var hi = self.spans.len
  while lo < hi:
    let mid = (lo + hi) div 2
    if self.spans[mid].start + self.spans[mid].len <= ls + col: lo = mid + 1 else: hi = mid
  var k = lo
  while col < e:
    let abs = ls + col
    var runEnd = e
    var col2 = tc
    var bg = -1
    var bold = false
    if k < self.spans.len and self.spans[k].start <= abs:
      let sp = self.spans[k]
      runEnd = min(e, sp.start + sp.len - ls)
      if sp.color >= 0: col2 = spanColor(sp.color, tc.a)
      bg = sp.background
      bold = sp.bold
      if runEnd >= sp.start + sp.len - ls: inc k
    elif k < self.spans.len:
      runEnd = min(e, self.spans[k].start - ls)
    if runEnd <= col: runEnd = min(e, col + 1)     # malformed (overlapping / negative) spans: always progress
    let w = self.widthOfCharacters(line, col, runEnd - col)
    if bg >= 0: img.fillRectF(xpos, y, w, self.fontHeight(), spanColor(bg, opacity))
    self.drawChars(img, line, col, runEnd - col, xpos, y, col2, bold)
    xpos += w
    col = runEnd

proc render*(self: TextField, target: pixie.Image, opacity: float = 1.0) =
  if not self.hasFont(): return
  self.lastRenderStamp = epochTime()
  let x0 = int(round(self.left)); let y0 = int(round(self.top))
  let w = int(round(self.widthVal)); let h = int(round(self.heightVal))
  if w <= 0 or h <= 0: return
  # background (Kha: g.fillRect(left, top, width, height) with backgroundColor)
  target.fillRectF(self.left, self.top, self.widthVal, self.heightVal, self.backgroundColor.withAlpha(opacity))
  # scissor == render into layer
  let layer = newImage(w, h)
  let ox = self.left - float(x0)
  let oy = self.top - float(y0)
  let fh = self.fontHeight()
  var ypos = oy
  var startRow = self.scrollTop
  var endRow = startRow + self.maxVisibleLines()
  if startRow > 0:
    dec startRow
    ypos -= fh
  if endRow > self.lines.len: endRow = self.lines.len
  if endRow < self.lines.len: inc endRow
  let tc = self.textColor.withAlpha(opacity)
  let stc = self.selectedTextColor.withAlpha(opacity)
  let sbc = self.selectedBackgroundColor.withAlpha(opacity)
  let sel = self.selection
  for i in startRow ..< endRow:
    var xpos = ox - self.scrollLeft
    let line = self.lines[i]
    let hasSel = self.hasSelection()
    if hasSel and i >= sel.start.row and i <= sel.finish.row:
      let sc = clamp(sel.start.column, 0, line.len)
      let ec = clamp(sel.finish.column, 0, line.len)
      if i == sel.start.row and sel.start.row == sel.finish.row:
        self.drawStyled(layer, line, i, 0, sc, xpos, ypos, tc, opacity)
        xpos += self.widthOfCharacters(line, 0, sc)
        let sw = self.widthOfCharacters(line, sc, ec - sc)
        layer.fillRectF(xpos, ypos, sw, fh, sbc)
        self.drawChars(layer, line, sc, ec - sc, xpos, ypos, stc)
        xpos += sw
        self.drawStyled(layer, line, i, ec, line.len, xpos, ypos, tc, opacity)
      elif i == sel.start.row:
        self.drawStyled(layer, line, i, 0, sc, xpos, ypos, tc, opacity)
        xpos += self.widthOfCharacters(line, 0, sc)
        layer.fillRectF(xpos, ypos, self.widthOfCharacters(line, sc, line.len - sc), fh, sbc)
        self.drawChars(layer, line, sc, line.len - sc, xpos, ypos, stc)
      elif i == sel.finish.row:
        layer.fillRectF(xpos, ypos, self.widthOfCharacters(line, 0, ec), fh, sbc)
        self.drawChars(layer, line, 0, ec, xpos, ypos, stc)
        xpos += self.widthOfCharacters(line, 0, ec)
        self.drawStyled(layer, line, i, ec, line.len - ec, xpos, ypos, tc, opacity)
      else:
        layer.fillRectF(xpos, ypos, self.widthOfCharacters(line, 0, line.len), fh, sbc)
        self.drawChars(layer, line, 0, line.len, xpos, ypos, stc)
    else:
      self.drawStyled(layer, line, i, 0, line.len, xpos, ypos, tc, opacity)
    ypos += fh
  if self.caret.row > -1 and self.caret.column > -1 and self.caretVisible():
    layer.fillRectF(self.caretLeft() - float(x0), self.caretTop() - float(y0),
                    self.caretWidth(), self.caretHeight(), tc)
  target.draw(layer, translate(vec2(float32(x0), float32(y0))))
