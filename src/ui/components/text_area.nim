## Multi-line text input with scrollbars (port of haxe.ui.components.TextArea).

import std/[options, strutils, unicode, math]
import ../core/component
export component
import ../core/interactive_component
import ../core/text_input
import ../components/image
import ../components/decorator
import ../components/horizontal_scroll
import ../components/vertical_scroll
import ../components/scroll
import ../geom/size as geomSize
import ../layouts/default_layout
import ../layouts/layout as layoutMod
import ../styles/style
import ../util/variant
import ../validation/invalidation_flags
import ../events/ui_event
import ../events/mouse_event
import ../events/focus_event
import ../behaviours/behaviour
import ../behaviours/data_behaviour
export interactive_component
export default_layout

type
  TextArea* = ref object of InteractiveComponent
    autoScrollToBottomVal*: bool
    wrapVal*: bool
    restrictAllowed*: proc(r: Rune): bool {.closure.}
    restrictCharsVal*: string
    placeholderVal*: string
    hasPlaceholder*: bool
    eventsRegistered*: bool
    scrollChangeCb*: proc(e: UIEvent) {.closure.}

  TextAreaLayout* = ref object of DefaultLayout

proc newTextArea*(text: string = ""): TextArea

proc iconOf(c: Component): Image = findComponent[Image](c, "", false)
proc hscrollOf(c: Component): HorizontalScroll = findComponent[HorizontalScroll](c, "", false)
proc vscrollOf(c: Component): VerticalScroll = findComponent[VerticalScroll](c, "", false)

# ------------------------------------------------------------------ layout
proc newTextAreaLayout*(): TextAreaLayout = TextAreaLayout()

proc iconPosition(self: TextAreaLayout): string =
  if self.component.style.isNil or self.component.style.iconPosition.isNone: "left"
  else: self.component.style.iconPosition.get()

method usableSize*(self: TextAreaLayout): Size =
  result = procCall self.DefaultLayout.usableSize()
  let hs = hscrollOf(self.component)
  let vs = vscrollOf(self.component)
  var w = result.width
  var h = result.height
  if not hs.isNil and not self.hidden(hs): h -= hs.componentHeight()
  if not vs.isNil and not self.hidden(vs): w -= vs.componentWidth()
  result = newSize(w, h)

method repositionChildren*(self: TextAreaLayout) =
  let c = self.component
  let deco = findComponent[Decorator](c, "", false)
  var decoWidth = 0.0
  if not deco.isNil:
    deco.left = c.width() - deco.width() - self.borderSize()
    deco.top = self.borderSize()
    decoWidth = deco.width()
  let hs = hscrollOf(c)
  let vs = vscrollOf(c)
  let ucx = self.innerWidth()
  let ucy = self.innerHeight()
  if not hs.isNil and not self.hidden(hs):
    hs.left = self.paddingLeft()
    hs.top = ucy - hs.componentHeight() + self.paddingBottom()
  var vscrollWidth = 0.0
  if not vs.isNil and not self.hidden(vs):
    vs.left = ucx - vs.componentWidth() + self.paddingRight() + self.paddingLeft() - self.borderSize() - decoWidth
    vs.top = self.borderSize()
    vscrollWidth = vs.componentWidth()
  let icon = iconOf(c)
  var xpos = self.paddingLeft()
  if not icon.isNil:
    case self.iconPosition()
    of "left":
      icon.left = xpos + 3
      icon.top = (c.componentHeight() / 2) - (icon.componentHeight() / 2)
      xpos += icon.componentWidth() + self.horizontalSpacing()
    of "right":
      icon.left = c.componentWidth() - icon.componentWidth() - self.paddingRight() - 3 - vscrollWidth - decoWidth
      icon.top = (c.componentHeight() / 2) - (icon.componentHeight() / 2)
    else: discard
  if c.hasTextInput():
    let inp = c.getTextInput()
    inp.left = xpos + (self.borderSize() * 2)
    inp.top = self.paddingTop() + (self.borderSize() * 2)

method resizeChildren*(self: TextAreaLayout) =
  let c = self.component
  var offset = 0.0
  let deco = findComponent[Decorator](c, "", false)
  if not deco.isNil:
    deco.height = c.height() - (self.borderSize() * 2)
    offset += deco.width()
  let icon = iconOf(c)
  if not icon.isNil: offset += icon.width()
  let hs = hscrollOf(c)
  let vs = vscrollOf(c)
  let us = self.usableSize()
  if not hs.isNil and not self.hidden(hs):
    hs.width = us.width
  if not vs.isNil and not self.hidden(vs):
    vs.height = us.height - (self.borderSize() * 2) + self.paddingTop() + self.paddingBottom()
    offset += vs.width()
  if c.hasTextInput():
    let inp = c.getTextInput()
    inp.width = us.width - 0 - ((self.borderSize() - 1) * 2) - offset
    inp.height = us.height - 0 - ((self.borderSize() - 1) * 2)

# ------------------------------------------------------------------ helpers
proc buildRestrict(spec: string): proc(r: Rune): bool {.closure.} =
  ## Haxe RestrictChars: "abc0-9" = only these, "^abc" = anything except; backslash escapes a char
  var incR, excR: seq[(int, int)]
  let rs = spec.toRunes
  var i = 0
  proc readChar(i: var int): (int, bool) =
    if rs[i] == Rune('\\') and i + 1 < rs.len:
      result = (int(rs[i + 1]), true); i += 2
    else:
      result = (int(rs[i]), false); inc i
  while i < rs.len:
    var neg = false
    if rs[i] == Rune('^'):
      neg = true; inc i
      if i >= rs.len: break
    let (a, _) = readChar(i)
    var b = a
    if i + 1 < rs.len and rs[i] == Rune('-'):
      inc i
      b = readChar(i)[0]
    if neg: excR.add((a, b)) else: incR.add((a, b))
  result = proc(r: Rune): bool =
    let c = int(r)
    for (a, b) in excR:
      if c >= a and c <= b: return false
    if incR.len == 0: return true
    for (a, b) in incR:
      if c >= a and c <= b: return true
    false

proc textValue(ta: TextArea): string = ta.behaviours.get("text").toString()

proc scrollToBottom*(self: TextArea) =
  let vs = vscrollOf(self)
  if not vs.isNil: vs.pos = vs.max
proc scrollToTop*(self: TextArea) =
  let vs = vscrollOf(self)
  if not vs.isNil: vs.pos = 0

proc validateText(ta: TextArea, textIn: string) =
  var text = textIn
  let placeholderVisible = text.len == 0
  if not ta.restrictAllowed.isNil:
    var filtered = ""
    for r in text.runes:
      if ta.restrictAllowed(r): filtered.add r.toUTF8
    text = filtered
  if ta.hasPlaceholder:
    if not ta.focus():
      if text.len == 0:
        text = ta.placeholderVal
        ta.addClass(":empty")
      elif text != ta.placeholderVal:
        ta.removeClass(":empty")
    else:
      ta.removeClass(":empty")
      if text == ta.placeholderVal: text = ""
  elif placeholderVisible:
    ta.removeClass(":empty")
  ta.getTextInput().text = text
  ta.getTextInput().invalidateComponent(InvalidationFlag.Measure)
  ta.invalidateComponentLayout()

# ------------------------------------------------------------------ composite: scrollbars
proc registerTextAreaEvents*(self: TextArea)

proc checkScrolls*(self: TextArea) =
  if not self.hasTextInput(): return
  let ti = self.getTextInput()
  var hs = hscrollOf(self)
  if ti.textWidth() - ti.width() > 1:
    if hs.isNil:
      hs = newHorizontalScroll()
      hs.percentWidth = some(100.0)
      hs.id = "textarea-hscroll"
      hs.allowFocus = false
      discard self.addComponent(hs)
      self.registerTextAreaEvents()
    hs.max = ti.inputData.hscrollMax
    hs.pos = ti.inputData.hscrollPos
    hs.pageSize = ti.inputData.hscrollPageSize
  elif not hs.isNil:
    discard self.removeComponent(hs)
  var vs = vscrollOf(self)
  if ti.textHeight() - ti.height() > 1:
    if vs.isNil:
      vs = newVerticalScroll()
      if ti.inputData.vscrollPageStep > 0: vs.increment = ti.inputData.vscrollPageStep
      vs.percentHeight = some(100.0)
      vs.id = "textarea-vscroll"
      vs.allowFocus = false
      discard self.addComponent(vs)
      self.registerTextAreaEvents()
    vs.max = ti.inputData.vscrollMax
    vs.pos = ti.inputData.vscrollPos
    vs.pageSize = ti.inputData.vscrollPageSize
    if self.autoScrollToBottomVal: self.scrollToBottom()
  elif not vs.isNil:
    discard self.removeComponent(vs)

proc applyAutoHeight(self: TextArea) =
  if self.style.isNil or not self.style.autoHeight.get(false) or not self.hasTextInput(): return
  var newHeight = self.getTextInput().textHeight() + 8
  if self.style.maxHeight.isSome and newHeight > self.style.maxHeight.get():
    newHeight = self.style.maxHeight.get()
  if newHeight > 0 and self.height() != newHeight:
    self.height = newHeight

method validateComponentLayout*(self: TextArea): bool =
  result = procCall self.InteractiveComponent.validateComponentLayout()
  self.applyAutoHeight()
  self.checkScrolls()

# ------------------------------------------------------------------ behaviours
type
  TextAreaRestrictBehaviour* = ref object of DataBehaviour
  TextAreaReadOnlyBehaviour* = ref object of DataBehaviour
  TextAreaPlaceholderBehaviour* = ref object of DataBehaviour
  TextAreaTextBehaviour* = ref object of DataBehaviour
  TextAreaWrapBehaviour* = ref object of DataBehaviour
  TextAreaIconBehaviour* = ref object of DataBehaviour

method validateData*(self: TextAreaReadOnlyBehaviour) =
  let ti = TextArea(self.component).getTextInput()
  ti.readOnly = self.value.toBool()

method validateData*(self: TextAreaRestrictBehaviour) =
  let ta = TextArea(self.component)
  ta.restrictCharsVal = self.value.toString()
  ta.restrictAllowed = if ta.restrictCharsVal.len == 0: nil else: buildRestrict(ta.restrictCharsVal)
  validateText(ta, ta.textValue())

method validateData*(self: TextAreaPlaceholderBehaviour) =
  let ta = TextArea(self.component)
  ta.hasPlaceholder = not self.value.isNull
  ta.placeholderVal = self.value.toString()
  validateText(ta, ta.textValue())

method validateData*(self: TextAreaTextBehaviour) =
  let ta = TextArea(self.component)
  validateText(ta, if self.value.isNull: "" else: self.value.toString())
  if ta.autoScrollToBottomVal: ta.scrollToBottom()

method validateData*(self: TextAreaWrapBehaviour) =
  let ta = TextArea(self.component)
  ta.wrapVal = self.value.toBool()
  ta.getTextInput().displayData.wordWrap = ta.wrapVal
  ta.getTextInput().invalidateComponent(InvalidationFlag.Style)

method validateData*(self: TextAreaIconBehaviour) =
  let ta = TextArea(self.component)
  var icon = iconOf(ta)
  if self.value.isNull and not icon.isNil:
    discard ta.removeComponent(icon)
  elif not self.value.isNull:
    if icon.isNil:
      icon = newImage()
      icon.id = "textarea-icon"
      icon.addClass("icon")
      discard ta.addComponentAt(icon, 0)
    icon.resource = self.value

proc registerTextAreaBehaviours(self: TextArea) =
  template reg(name: string, T: typedesc, def: Variant) =
    self.behaviours.register(name, proc(c: ComponentRoot): Behaviour =
      let b = T(); b.initBehaviour(c); b, def)
  reg("restrictChars", TextAreaRestrictBehaviour, newVariant())
  reg("readOnly", TextAreaReadOnlyBehaviour, toVariant(false))
  reg("placeholder", TextAreaPlaceholderBehaviour, newVariant())
  reg("text", TextAreaTextBehaviour, newVariant())
  reg("wrap", TextAreaWrapBehaviour, toVariant(true))
  reg("icon", TextAreaIconBehaviour, newVariant())

# ------------------------------------------------------------------ events
proc registerTextAreaEvents*(self: TextArea) =
  let ta = self
  let ti = ta.getTextInput()
  if ti.inputData.onChangedCallback.isNil:
    ti.multiline = true
    ti.inputData.onChangedCallback = proc() =
      if not ta.hasClass(":empty"):
        ta.behaviours.set("text", toVariant(ta.getTextInput().text))
        ta.dispatch(newUIEvent(EventChange))
        ta.applyAutoHeight()
        ta.checkScrolls()
  if ti.inputData.onScrollCallback.isNil:
    ti.inputData.onScrollCallback = proc() =
      let hs = hscrollOf(ta)
      if not hs.isNil: hs.pos = ta.getTextInput().inputData.hscrollPos
      let vs = vscrollOf(ta)
      if not vs.isNil: vs.pos = ta.getTextInput().inputData.vscrollPos
  proc onScrollChange(e: UIEvent) {.closure.} =
    ta.applyAutoHeight()
    let hs = hscrollOf(ta)
    if not hs.isNil: ta.getTextInput().inputData.hscrollPos = hs.pos
    let vs = vscrollOf(ta)
    if not vs.isNil: ta.getTextInput().inputData.vscrollPos = vs.pos
    ta.getTextInput().invalidateComponent(InvalidationFlag.Data)
  if ta.scrollChangeCb.isNil: ta.scrollChangeCb = onScrollChange
  let hs = hscrollOf(ta)
  if not hs.isNil and not hs.hasEvent(EventChange, ta.scrollChangeCb): hs.registerEvent(EventChange, ta.scrollChangeCb)
  let vs = vscrollOf(ta)
  if not vs.isNil and not vs.hasEvent(EventChange, ta.scrollChangeCb): vs.registerEvent(EventChange, ta.scrollChangeCb)
  if not ta.eventsRegistered:
    ta.eventsRegistered = true
    ta.registerEvent(EventMouseWheel, proc(e: MouseEvent) =
      if ta.getTextInput().inputData.vscrollNativeWheel: return
      let vs = vscrollOf(ta)
      if vs.isNil: return
      e.canceled = true
      var step = 20.0
      if ta.getTextInput().inputData.vscrollPageStep > 0:
        step = ta.getTextInput().inputData.vscrollPageStep
      elif not ta.getTextInput().textStyleVal.isNil and ta.getTextInput().textStyleVal.fontSize.isSome:
        step = ceil((ta.getTextInput().textStyleVal.fontSize.get() + 1) / 10) * 10
      if e.delta > 0: vs.pos = vs.pos - step
      elif e.delta < 0: vs.pos = vs.pos + step)
    ta.registerEvent(EventMouseDown, proc(e: MouseEvent) = ta.focus = true)
    ta.registerEvent(EventFocusIn, proc(e: FocusEvent) =
      ta.getTextInput().focus()
      validateText(ta, ta.textValue()))
    ta.registerEvent(EventFocusOut, proc(e: FocusEvent) =
      ta.getTextInput().blur()
      validateText(ta, ta.textValue()))

proc newTextArea*(text: string = ""): TextArea =
  result = TextArea(wrapVal: true)
  result.layoutFactory = proc(): Layout = newTextAreaLayout()
  result.initInteractiveComponent()
  result.addTypeClasses("TextArea", "InteractiveComponent")
  discard result.createTextInput()
  result.registerTextAreaBehaviours()
  result.behaviours.applyDefaults()
  result.registerTextAreaEvents()
  if text.len > 0: result.behaviours.set("text", toVariant(text))

# ------------------------------------------------------------------ public API
proc text*(self: TextArea): string = self.textValue()
proc `text=`*(self: TextArea, val: string) = self.behaviours.set("text", toVariant(val))
proc placeholder*(self: TextArea): string = self.placeholderVal
proc `placeholder=`*(self: TextArea, val: string) = self.behaviours.set("placeholder", toVariant(val))
proc restrictChars*(self: TextArea): string = self.restrictCharsVal
proc `restrictChars=`*(self: TextArea, val: string) = self.behaviours.set("restrictChars", toVariant(val))
proc wrap*(self: TextArea): bool = self.wrapVal
proc `wrap=`*(self: TextArea, val: bool) = self.behaviours.set("wrap", toVariant(val))
proc autoScrollToBottom*(self: TextArea): bool = self.autoScrollToBottomVal
proc `autoScrollToBottom=`*(self: TextArea, val: bool) = self.autoScrollToBottomVal = val
proc icon*(self: TextArea, val: string) = self.behaviours.set("icon", toVariant(val))
proc isBlank*(self: TextArea): bool = self.text().strip().len == 0
