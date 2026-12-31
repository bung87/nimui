## Pixie implementation of TextInput (port of kha TextInputImpl.hx). Editing lives in text_field.nim.

import std/[options, strutils, math, unicode]
import pixie
import ../../../core/component_base
import ../../../styles/style
import ../../text_base
import ./font_data
import ./pixie_text
import ./text_field
when defined(nimuiHarfTtf):
  import ./harfnim_text
import ../../text_input_hooks
import ../../text_display_impl     # pixieColor

proc normalizeText(text: string): string = text.replace("\\n", "\n")

proc intToColor(rgb: int): pixie.Color =
  color(float32((rgb shr 16) and 0xFF) / 255, float32((rgb shr 8) and 0xFF) / 255,
        float32(rgb and 0xFF) / 255, 1.0)

proc initTextInputImpl*(self: TextInput) =
  ## creates the editor core and wires its notifications (Haxe: new() + _tf.notify(...))
  self.tf = newTextField()
  let selfRef = self
  self.tf.textChangedCbs.add proc(text: string) =
    if text == selfRef.textVal: return
    selfRef.textVal = text
    if not selfRef.inputData.onChangedCallback.isNil: selfRef.inputData.onChangedCallback()
  self.tf.caretMovedCbs.add proc() =
    selfRef.inputData.hscrollPos = selfRef.tf.scrollLeft
    selfRef.inputData.vscrollPos = float(selfRef.tf.scrollTop)
    if not selfRef.inputData.onScrollCallback.isNil: selfRef.inputData.onScrollCallback()

method focus*(self: TextInput) =
  self.tf.id = (if self.parentComponent.isNil: "" else: self.parentComponent.id) & "_tf"
  self.tf.focus()
  startTextInput()

method blur*(self: TextInput) =
  self.tf.blur()
  if currentFocus.isNil: stopTextInput()

method validateData*(self: TextInput) =
  self.tf.text = normalizeText(self.textVal)
  self.tf.scrollLeft = self.inputData.hscrollPos
  self.tf.scrollTop = int(self.inputData.vscrollPos)
  self.tf.spans = self.inputData.styleSpans

method validateStyle*(self: TextInput): bool =
  if self.textStyleVal.isNil: return false
  let st = self.textStyleVal
  self.tf.multiline = self.displayData.multiline
  self.tf.wordWrap = self.displayData.wordWrap
  self.tf.password = self.inputData.password
  self.tf.readOnly = self.inputData.readOnly
  self.implTextAlign = st.textAlign.get("")
  if st.fontSize.isSome and self.implFontSize != st.fontSize.get():
    self.implFontSize = st.fontSize.get()
    self.tf.fontSize = int(self.implFontSize)
    result = true
  if not self.fontInfo.data.isNil:
    let face = self.fontInfo.data.pick(st.fontBold.get(false))
    when defined(nimuiHarfTtf):
      if face != self.implFont or hasHarfnimFont(self.implFont):
        self.implFont = face
        if hasHarfnimFont(self.implFont):
          self.tf.harfFont = self.implFont.harfnimFace
          self.tf.harfBoldFont = (if hasHarfnimFont(self.fontInfo.data.bold): self.fontInfo.data.bold.harfnimFace else: self.implFont.harfnimFace)
        elif not self.implFont.typeface.isNil:
          self.tf.font = self.implFont.typeface
          self.tf.boldFont = (if self.fontInfo.data.bold.isNil: nil else: self.fontInfo.data.bold.typeface)
        result = true
    else:
      if face != self.implFont:
        self.implFont = face
        self.tf.font = self.implFont.typeface
        self.tf.boldFont = (if self.fontInfo.data.bold.isNil: nil else: self.fontInfo.data.bold.typeface)
        result = true
  if st.color.isSome and self.implColor != st.color.get():
    self.implColor = st.color.get()
    self.tf.textColor = intToColor(self.implColor)
  if st.backgroundColor.isSome and self.implBackgroundColor != st.backgroundColor.get():
    self.implBackgroundColor = st.backgroundColor.get()
    self.tf.backgroundColor = intToColor(self.implBackgroundColor)

method validateDisplay*(self: TextInput) =
  if self.widthVal > 0: self.tf.width = self.widthVal
  if self.heightVal > 0: self.tf.height = self.heightVal

method measureText*(self: TextInput) =
  if not self.tf.hasFont(): return
  let fh = self.tf.fontHeight()
  if self.textVal.len == 0:
    self.textWidthVal = 0
    self.textHeightVal = fh + 2
    return
  if self.widthVal <= 0:
    var w = 0.0
    for line in self.textVal.split('\n'):
      w = max(w, self.tf.widthOfCharacters(line.toRunes, 0, line.runeLen))
    self.textWidthVal = w
    self.textHeightVal = fh
    return
  self.tf.width = self.widthVal
  self.textWidthVal = self.tf.requiredWidth()
  self.textHeightVal = self.tf.requiredHeight()
  if self.textHeightVal <= 0: self.textHeightVal = fh
  self.textHeightVal += 2
  let rw = self.tf.requiredWidth()
  self.inputData.hscrollMax = rw - self.tf.width
  self.inputData.hscrollPageSize = if rw > 0: (self.tf.width * self.inputData.hscrollMax) / rw else: 0
  let nl = self.tf.numLines()
  self.inputData.vscrollMax = float(nl - self.tf.maxVisibleLines())
  self.inputData.vscrollPageSize = if nl > 0: (float(self.tf.maxVisibleLines()) * self.inputData.vscrollMax) / float(nl) else: 0

method renderTo*(self: TextInput, target: pixie.Image, x, y: float, opacity: float = 1.0) =
  # layouts set widthVal/heightVal directly: keep the backend editor in sync so its background cannot keep a stale default size
  if self.widthVal > 0 and self.tf.width != self.widthVal: self.tf.width = self.widthVal
  if self.heightVal > 0 and self.tf.height != self.heightVal: self.tf.height = self.heightVal
  self.tf.left = x + self.leftVal
  self.tf.top = y + self.topVal + 1
  self.tf.render(target, opacity)

method dispose*(self: TextInput) =
  if not self.tf.isNil:
    self.tf.destroy()
    self.tf = nil
  self.parentComponent = nil

# ---- caret / selection accessors (TextBase.caretIndex & co)
proc caretIndex*(self: TextInput): int = (if self.tf.isNil: 0 else: self.tf.caretPosition())
proc `caretIndex=`*(self: TextInput, v: int) = self.tf.caretPosition = v
proc selectionStartIndex*(self: TextInput): int = self.tf.selectionStart()
proc selectionEndIndex*(self: TextInput): int = self.tf.selectionEnd()
proc `selectionStartIndex=`*(self: TextInput, v: int) =
  self.tf.setSelection(v, max(v, self.tf.selectionEnd()))
proc `selectionEndIndex=`*(self: TextInput, v: int) =
  self.tf.setSelection(min(v, max(0, self.tf.selectionStart())), v)
