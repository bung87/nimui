## DOM implementation of TextInput: a native <input>/<textarea> element does the editing
## (caret, selection, IME, clipboard, mobile keyboards); this module keeps it in sync with TextBase.
import std/[options, strutils, math, dom, unicode]
import ../../../core/component_base
import ../../../styles/style
import ../../text_base
import ./font_data
import ./text_field
import ../../text_input_hooks
import ./text_display_impl
import ../../web/dom_util

proc selStartJs(e: Element): int {.importjs: "(#.selectionStart || 0)".}
proc selEndJs(e: Element): int {.importjs: "(#.selectionEnd || 0)".}
proc setSelJs(e: Element, a, b: int) {.importjs: "(function(e,a,b){ try { e.setSelectionRange(a, b); } catch (x) {} })(#, #, #)".}
proc getValueJs(e: Element): cstring {.importjs: "#.value".}
proc setValueJs(e: Element, v: cstring) {.importjs: "#.value = #".}
proc scrollLeftJs(e: Element): float {.importjs: "#.scrollLeft".}
proc installTouchScroll(e: Element) {.importjs: "(function(el){ var sy=0,sx=0,st=0,sl=0,on=false; el.addEventListener('touchstart',function(e){ if(e.touches.length!==1){on=false;return;} var t=e.touches[0]; sy=t.clientY; sx=t.clientX; st=el.scrollTop; sl=el.scrollLeft; on=true; },{passive:true}); el.addEventListener('touchmove',function(e){ if(!on||e.touches.length!==1) return; var t=e.touches[0]; el.scrollTop=st+(sy-t.clientY); el.scrollLeft=sl+(sx-t.clientX); },{passive:true}); el.addEventListener('touchend',function(){on=false;}); el.addEventListener('touchcancel',function(){on=false;}); })(#)".}
  ## the element is overflow:hidden and the page has touch-action:none, so nothing scrolls it by finger: drag it here
  ## (the 'scroll' listener below mirrors the position into the toolkit scrollbar)

proc scrollTopJs(e: Element): float {.importjs: "#.scrollTop".}
proc setScrollLeftJs(e: Element, v: float) {.importjs: "#.scrollLeft = #".}
proc setScrollTopJs(e: Element, v: float) {.importjs: "#.scrollTop = #".}
proc focusJs(e: Element) {.importjs: "#.focus({preventScroll: true})".}
proc blurJs(e: Element) {.importjs: "#.blur()".}
proc onJs(e: Element, ev: cstring, cb: proc() {.closure.}) {.importjs: "#.addEventListener(#, #)".}

proc getPropJs(e: Element, name: cstring): cstring {.importjs: "#.style.getPropertyValue(#)".}
proc setInnerHtml(e: Element, h: cstring) {.importjs: "#.innerHTML = #".}
proc ensureSelectionStyle() {.importjs: "(function(){ if (document.getElementById('nimui-hl-style')) return; var s = document.createElement('style'); s.id = 'nimui-hl-style'; s.textContent = 'textarea.nimui-hl::selection{background:rgba(51,144,255,.35);color:transparent}textarea.nimui-hl{-webkit-text-fill-color:transparent}'; document.head.appendChild(s); })()".}
proc addClassJs(e: Element, c: cstring) {.importjs: "#.classList.add(#)".}
proc removeClassJs(e: Element, c: cstring) {.importjs: "#.classList.remove(#)".}
proc caretColorJs(e: Element, c: cstring) {.importjs: "#.style.caretColor = #".}

proc normalizeText(text: string): string = text.replace("\\n", "\n")

proc rgbCss(rgb: int): string =
  "rgb(" & $((rgb shr 16) and 0xFF) & "," & $((rgb shr 8) and 0xFF) & "," & $(rgb and 0xFF) & ")"

{.emit: """
var nimuiHlColors = {};
function nimuiHlHex(c) { var h = nimuiHlColors[c]; if (!h) { h = nimuiHlColors[c] = '#' + ('000000' + c.toString(16)).slice(-6); } return h; }
function nimuiHlEsc(s) {
  if (s.indexOf('&') < 0 && s.indexOf('<') < 0 && s.indexOf('>') < 0) return s;
  return s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
}
// text: JS string; f: flat spans [start, len, color, background, bold] * n (positions in characters / code points)
function nimuiBuildHl(text, f) {
  var astral = /[\ud800-\udfff]/.test(text);
  var cps = astral ? Array.from(text) : null;
  var n = astral ? cps.length : text.length;
  var piece = astral ? function (a, b) { return cps.slice(a, b).join(''); } : function (a, b) { return text.slice(a, b); };
  var out = [], pos = 0;
  for (var i = 0; i + 4 < f.length; i += 5) {
    var s = f[i], l = f[i + 1];
    if (s < pos) { l -= pos - s; s = pos; }          // overlapping / negative start: clip
    if (s >= n || l <= 0) continue;
    if (s + l > n) l = n - s;
    if (s > pos) out.push(nimuiHlEsc(piece(pos, s)));
    var css = '';
    if (f[i + 2] >= 0) css += 'color:' + nimuiHlHex(f[i + 2]) + ';';
    if (f[i + 3] >= 0) css += 'background:' + nimuiHlHex(f[i + 3]) + ';';
    if (f[i + 4]) css += 'font-weight:bold;';
    var t = nimuiHlEsc(piece(s, s + l));
    out.push(css ? '<span style="' + css + '">' + t + '</span>' : t);
    pos = s + l;
  }
  if (pos < n) out.push(nimuiHlEsc(piece(pos, n)));
  out.push('\u200b');                                // keeps a trailing empty line scrollable
  return out.join('');
}
""".}
proc buildHlHtml(text: cstring, flat: seq[int]): cstring {.importjs: "nimuiBuildHl(#, #)".}

proc ensureHl(self: TextInput): bool =
  ## true when a coloured layer is wanted (spans set, multiline); creates it, or removes it when the spans are gone
  let tf = self.tf
  let el = tf.el
  if el.isNil: return false
  if self.inputData.styleSpans.len == 0 or not self.displayData.multiline:
    if not tf.hl.isNil:
      tf.hl = nil
      removeClassJs(el, "nimui-hl")
      caretColorJs(el, "")
    return false
  if tf.hl.isNil:
    ensureSelectionStyle()
    let d = createEl("div")
    d.setCss("position:absolute;margin:0;padding:0;border:0;box-sizing:border-box;overflow:hidden;pointer-events:none;" &
             "white-space:pre-wrap;overflow-wrap:break-word;")
    tf.hl = d
    addClassJs(el, "nimui-hl")
    tf.hlBoxStale = true
    tf.hlHtmlStale = true
  true

proc syncSpansBox(self: TextInput) =
  ## font / box / colour of the layer: only when the style or the display changed (validateStyle / validateDisplay)
  if not self.ensureHl(): return
  let tf = self.tf
  let el = tf.el
  let d = tf.hl
  for prop in ["font", "line-height", "text-align", "width", "height", "left", "top"]:
    d.setProp(cstring(prop), el.getPropJs(cstring(prop)))
  let base = if self.implColor >= 0: self.implColor else: 0
  d.setProp("color", cstring(rgbCss(base)))
  caretColorJs(el, cstring(rgbCss(base)))
  tf.hlBoxStale = false

proc syncSpansHtml(self: TextInput, textChanged: bool) =
  ## the coloured runs: rebuilt only when the spans or the text changed
  if not self.ensureHl(): return
  let tf = self.tf
  if tf.hlBoxStale: self.syncSpansBox()
  if not (tf.hlHtmlStale or textChanged or tf.hlRev != self.inputData.styleSpansRev): return
  tf.hlRev = self.inputData.styleSpansRev
  tf.hlHtmlStale = false
  var flat = newSeqOfCap[int](self.inputData.styleSpans.len * 5)
  for sp in self.inputData.styleSpans:
    flat.add sp.start; flat.add sp.len; flat.add sp.color; flat.add sp.background; flat.add (if sp.bold: 1 else: 0)
  setInnerHtml(tf.hl, buildHlHtml(cstring(normalizeText(self.textVal)), flat))
  setScrollTopJs(tf.hl, scrollTopJs(tf.el)); setScrollLeftJs(tf.hl, scrollLeftJs(tf.el))

proc buildElement(self: TextInput) =
  ## (re)create the native element for the current single/multi-line mode
  let tf = self.tf
  let multi = self.displayData.multiline
  if not tf.el.isNil and tf.multiline == multi: return
  if not tf.el.isNil: removeSelf(tf.el)
  tf.multiline = multi
  let el = createEl(if multi: "textarea" else: "input")
  if not multi: el.setAttr("type", if self.inputData.password: "password" else: "text")
  el.setAttr("autocomplete", "off"); el.setAttr("spellcheck", "false")
  el.setCss("position:absolute;margin:0;padding:0;border:0;outline:none;background:transparent;" &
            "box-sizing:border-box;resize:none;overflow:hidden;pointer-events:auto;white-space:" &
            (if multi: "pre-wrap" else: "pre") & ";")
  tf.el = el
  tf.lastText = ""
  if multi: installTouchScroll(el)
  let selfRef = self
  el.onJs("input", proc() =
    let v = $getValueJs(el)
    if v == selfRef.textVal: return
    selfRef.textVal = v
    tf.lastText = v
    if not tf.hl.isNil: selfRef.syncSpansHtml(true)      # typing: keep the coloured layer's text in step until the app recomputes the spans
    if not selfRef.inputData.onChangedCallback.isNil: selfRef.inputData.onChangedCallback()
    for cb in tf.caretMovedCbs: cb())
  for ev in ["keyup", "click", "select"]:
    el.onJs(cstring(ev), proc() =
      for cb in tf.caretMovedCbs: cb())
  el.onJs("scroll", proc() =
    selfRef.inputData.hscrollPos = scrollLeftJs(el)
    selfRef.inputData.vscrollPos = scrollTopJs(el)
    if not tf.hl.isNil:
      setScrollTopJs(tf.hl, scrollTopJs(el)); setScrollLeftJs(tf.hl, scrollLeftJs(el))
    if not selfRef.inputData.onScrollCallback.isNil: selfRef.inputData.onScrollCallback())
  el.onJs("focus", proc() = currentFocus = tf)
  el.onJs("blur", proc() =
    if currentFocus == tf: currentFocus = nil)

proc initTextInputImpl*(self: TextInput) =
  self.tf = TextField()
  self.buildElement()

method focus*(self: TextInput) =
  self.buildElement()
  focusJs(self.tf.el)
  startTextInput()

method blur*(self: TextInput) =
  if not self.tf.el.isNil: blurJs(self.tf.el)
  if currentFocus.isNil: stopTextInput()

method validateData*(self: TextInput) =
  self.buildElement()
  var textWasSet = false
  if self.textVal != self.tf.lastText:        # cheap check first; the element value is only compared / set on a change
    let v = normalizeText(self.textVal)
    if $getValueJs(self.tf.el) != v: setValueJs(self.tf.el, cstring(v)); textWasSet = true
    self.tf.lastText = self.textVal
  setScrollLeftJs(self.tf.el, self.inputData.hscrollPos)
  setScrollTopJs(self.tf.el, self.inputData.vscrollPos)
  self.syncSpansHtml(textWasSet)
  if not self.tf.hl.isNil: setScrollTopJs(self.tf.hl, self.inputData.vscrollPos)

method validateStyle*(self: TextInput): bool =
  if self.textStyleVal.isNil: return false
  self.buildElement()
  let st = self.textStyleVal
  self.implTextAlign = st.textAlign.get("")
  if st.fontSize.isSome and self.implFontSize != st.fontSize.get():
    self.implFontSize = st.fontSize.get()
    result = true
  if not self.fontInfo.data.isNil and self.fontInfo.data != self.implFont:
    self.implFont = self.fontInfo.data
    result = true
  let css = cssFont(self)
  if css != self.implFontCss:
    self.implFontCss = css
    result = true
  if st.color.isSome: self.implColor = st.color.get()
  if st.backgroundColor.isSome: self.implBackgroundColor = st.backgroundColor.get()
  let fh = lineHeightFor(self.implFontSize)
  let align = if self.implTextAlign in ["left", "center", "right"]: self.implTextAlign else: "left"
  let el = self.tf.el
  el.setProp("font", cstring(self.implFontCss))
  el.setProp("line-height", cstring($fh & "px"))
  el.setProp("color", cstring(rgbCss(if self.implColor >= 0: self.implColor else: 0)))
  el.setProp("text-align", cstring(align))
  if self.inputData.readOnly: el.setAttr("readonly", "readonly") else: el.removeAttribute("readonly")
  el.setAttr("type", if self.displayData.multiline: "text" else: (if self.inputData.password: "password" else: "text"))
  self.tf.hlBoxStale = true
  self.syncSpansBox()

method validateDisplay*(self: TextInput) =
  self.buildElement()
  let el = self.tf.el
  if self.widthVal > 0: el.setProp("width", cstring($self.widthVal & "px"))
  if self.heightVal > 0: el.setProp("height", cstring($self.heightVal & "px"))
  el.setProp("left", cstring($self.leftVal & "px"))
  el.setProp("top", cstring($(self.topVal + 1) & "px"))
  el.setProp("overflow", if self.displayData.multiline and self.displayData.wordWrap: "hidden" else: "hidden")
  self.tf.hlBoxStale = true
  self.syncSpansBox()

method measureText*(self: TextInput) =
  if self.implFontCss.len == 0: self.implFontCss = cssFont(self)
  let font = self.implFontCss
  let fh = lineHeightFor(self.implFontSize)
  if self.textVal.len == 0:
    self.textWidthVal = 0
    self.textHeightVal = fh + 2
    return
  if self.widthVal <= 0 or not self.displayData.multiline:
    var w = 0.0
    for line in self.textVal.split('\n'): w = max(w, textWidthPx(font, line))
    self.textWidthVal = w
    self.textHeightVal = fh + 2
    if self.displayData.multiline: self.textHeightVal = fh * float(self.textVal.split('\n').len) + 2
    return
  let (lines, biggest) = wrapLines(font, normalizeText(self.textVal), self.widthVal)
  self.textWidthVal = biggest
  self.textHeightVal = fh * float(max(1, lines.len)) + 2
  self.inputData.hscrollMax = max(0.0, biggest - self.widthVal)
  self.inputData.hscrollPageSize = if biggest > 0: (self.widthVal * self.inputData.hscrollMax) / biggest else: 0
  let visible = max(1, int(self.heightVal / fh))
  self.inputData.vscrollMax = float(max(0, lines.len - visible))
  self.inputData.vscrollPageSize = if lines.len > 0: (float(visible) * self.inputData.vscrollMax) / float(lines.len) else: 0

method dispose*(self: TextInput) =
  if not self.tf.isNil:
    if not self.tf.el.isNil: removeSelf(self.tf.el)
    self.tf = nil
  self.parentComponent = nil

proc caretIndex*(self: TextInput): int = (if self.tf.isNil or self.tf.el.isNil: 0 else: selEndJs(self.tf.el))
proc `caretIndex=`*(self: TextInput, v: int) = setSelJs(self.tf.el, v, v)
proc selectionStartIndex*(self: TextInput): int = selStartJs(self.tf.el)
proc selectionEndIndex*(self: TextInput): int = selEndJs(self.tf.el)
proc `selectionStartIndex=`*(self: TextInput, v: int) = setSelJs(self.tf.el, v, max(v, selEndJs(self.tf.el)))
proc `selectionEndIndex=`*(self: TextInput, v: int) = setSelJs(self.tf.el, min(v, selStartJs(self.tf.el)), v)
