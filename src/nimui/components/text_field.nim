## Single-line text input box (port of haxe.ui.components.TextField).

import std/[options, strutils, unicode]
import ../core/component
export component
import ../core/interactive_component
import ../core/text_input
import ../components/image
import ../components/decorator
import ../geom/size as geomSize
import ../layouts/default_layout
import ../layouts/layout as layoutMod
import ../styles/style
import ../util/variant
import ../events/ui_event
import ../events/mouse_event
import ../events/keyboard_event
import ../events/focus_event
import ../behaviours/behaviour
import ../behaviours/data_behaviour
import ../behaviours/value_behaviour
export interactive_component
export default_layout
export data_behaviour

type
  TextField* = ref object of InteractiveComponent
    passwordVal*: bool
    originalPassword*: bool       # PasswordBehaviour.originalValue
    maxCharsVal*: int
    restrictCharsVal*: string
    restrictAllowed*: proc(r: Rune): bool {.closure.}
    placeholderVal*: string
    hasPlaceholder*: bool
    iconVal*: string

  TextFieldLayout* = ref object of DefaultLayout

proc newTextField*(text: string = ""): TextField

# ------------------------------------------------------------------ layout
proc iconPosition(self: TextFieldLayout): string =
  if self.component.style.isNil or self.component.style.iconPosition.isNone: "left"
  else: self.component.style.iconPosition.get()

proc iconOf(c: Component): Image = findComponent[Image](c, "", false)

proc newTextFieldLayout*(): TextFieldLayout = TextFieldLayout()

method usableSize*(self: TextFieldLayout): Size =
  result = procCall self.DefaultLayout.usableSize()
  let icon = iconOf(self.component)
  if not icon.isNil:
    result = newSize(result.width - (icon.componentWidth() + self.horizontalSpacing()), result.height)

method repositionChildren*(self: TextFieldLayout) =
  let c = self.component
  let icon = iconOf(c)
  var xpos = self.paddingLeft()

  let deco = findComponent[Decorator](c, "", false)
  var decoWidth = 0.0
  if not deco.isNil:
    deco.left = c.width() - deco.width() - self.borderSize()
    deco.top = self.borderSize()
    decoWidth = deco.width()

  if not icon.isNil:
    case self.iconPosition()
    of "left":
      icon.left = xpos
      icon.top = (c.componentHeight() / 2) - (icon.componentHeight() / 2)
      xpos += icon.componentWidth() + self.horizontalSpacing()
    of "right":
      icon.left = c.componentWidth() - icon.componentWidth() - self.paddingRight() - decoWidth
      icon.top = (c.componentHeight() / 2) - (icon.componentHeight() / 2)
    else: discard

  if c.hasTextInput():
    let inp = c.getTextInput()
    inp.left = xpos
    inp.top = self.paddingTop() + (c.componentHeight() / 2) -
              ((inp.height + self.paddingTop() + self.paddingBottom()) / 2)

method resizeChildren*(self: TextFieldLayout) =
  procCall self.DefaultLayout.resizeChildren()
  let c = self.component
  var offset = 0.0
  let deco = findComponent[Decorator](c, "", false)
  if not deco.isNil:
    deco.height = c.height() - (self.borderSize() * 2)
    offset = deco.width()
  if c.hasTextInput():
    let size = self.usableSize()
    let inp = c.getTextInput()
    inp.width = size.width - offset
    inp.height = size.height

method calcAutoSize*(self: TextFieldLayout, exclusions: seq[Component] = @[]): Size =
  var size = procCall self.DefaultLayout.calcAutoSize(exclusions)
  let c = self.component
  if c.hasTextInput():
    let inp = c.getTextInput()
    var w = size.width
    var h = size.height
    if inp.textWidth() + self.paddingLeft() + self.paddingRight() > w:
      w = inp.textWidth() + self.paddingLeft() + self.paddingRight()
    if inp.textHeight() + self.paddingTop() + self.paddingBottom() > h:
      h = inp.textHeight() + self.paddingTop() + self.paddingBottom()
    size = newSize(w, h)
  size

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

proc textValue(tf: TextField): string = tf.behaviours.get("text").toString()

proc validateText(tf: TextField, textIn: string) =
  var text = textIn
  let placeholderVisible = text.len == 0
  if tf.maxCharsVal > 0 and text.runeLen > tf.maxCharsVal and not placeholderVisible:
    text = text.runeSubStr(0, tf.maxCharsVal)
  if not tf.restrictAllowed.isNil:
    var filtered = ""
    for r in text.runes:
      if tf.restrictAllowed(r): filtered.add r.toUTF8
    text = filtered
  if tf.hasPlaceholder:
    if not tf.focus():
      if text.len == 0:
        text = tf.placeholderVal
        tf.behaviours.softSet("password", toVariant(false))
        tf.passwordVal = false
        tf.getTextInput().password = false
        tf.addClass(":empty")
      elif text != tf.placeholderVal:
        tf.passwordVal = tf.originalPassword
        tf.getTextInput().password = tf.originalPassword
        tf.removeClass(":empty")
    else:
      tf.removeClass(":empty")
      tf.passwordVal = tf.originalPassword
      tf.getTextInput().password = tf.originalPassword
  else:
    tf.passwordVal = tf.originalPassword
    tf.getTextInput().password = tf.originalPassword
    if placeholderVisible: tf.removeClass(":empty")
  tf.getTextInput().text = text
  tf.invalidateComponentLayout()

# ------------------------------------------------------------------ behaviours
type
  TextFieldPasswordBehaviour* = ref object of DataBehaviour
  TextFieldReadOnlyBehaviour* = ref object of DataBehaviour
  TextFieldMaxCharsBehaviour* = ref object of DataBehaviour
  TextFieldRestrictCharsBehaviour* = ref object of DataBehaviour
  TextFieldPlaceholderBehaviour* = ref object of DataBehaviour
  TextFieldTextBehaviour* = ref object of DataBehaviour
  TextFieldIconBehaviour* = ref object of DataBehaviour
  TextFieldCaretIndexBehaviour* = ref object of ValueBehaviour
  TextFieldSelStartBehaviour* = ref object of ValueBehaviour
  TextFieldSelEndBehaviour* = ref object of ValueBehaviour

method validateData*(self: TextFieldPasswordBehaviour) =
  let tf = TextField(self.component)
  tf.originalPassword = self.value.toBool()
  tf.passwordVal = tf.originalPassword
  tf.getTextInput().password = tf.originalPassword

method validateData*(self: TextFieldReadOnlyBehaviour) =
  let ti = TextField(self.component).getTextInput()
  ti.readOnly = self.value.toBool()

method validateData*(self: TextFieldMaxCharsBehaviour) =
  let tf = TextField(self.component)
  tf.maxCharsVal = if self.value.isNull: -1 else: self.value.toInt()
  validateText(tf, tf.textValue())

method validateData*(self: TextFieldRestrictCharsBehaviour) =
  let tf = TextField(self.component)
  tf.restrictCharsVal = self.value.toString()
  tf.restrictAllowed = if tf.restrictCharsVal.len == 0: nil else: buildRestrict(tf.restrictCharsVal)
  validateText(tf, tf.textValue())

method validateData*(self: TextFieldPlaceholderBehaviour) =
  let tf = TextField(self.component)
  tf.hasPlaceholder = not self.value.isNull
  tf.placeholderVal = self.value.toString()
  validateText(tf, tf.textValue())

method validateData*(self: TextFieldTextBehaviour) =
  let tf = TextField(self.component)
  validateText(tf, self.value.toString())
  if not self.value.isNull and self.value.toString() != "":
    self.value = toVariant(tf.getTextInput().text)

method validateData*(self: TextFieldIconBehaviour) =
  let tf = TextField(self.component)
  var icon = iconOf(tf)
  if self.value.isNull and not icon.isNil:
    discard tf.removeComponent(icon)
  elif not self.value.isNull:
    if icon.isNil:
      icon = newImage()
      icon.id = "textfield-icon"
      icon.addClass("icon")
      discard tf.addComponentAt(icon, 0)
    icon.resource = self.value

method get*(self: TextFieldCaretIndexBehaviour): Variant =
  toVariant(self.component.getTextInput().caretIndex)
method set*(self: TextFieldCaretIndexBehaviour, value: Variant) =
  procCall self.ValueBehaviour.set(value)
  self.component.syncComponentValidation()
  self.component.getTextInput().caretIndex = value.toInt()

method get*(self: TextFieldSelStartBehaviour): Variant =
  toVariant(self.component.getTextInput().selectionStartIndex)
method set*(self: TextFieldSelStartBehaviour, value: Variant) =
  procCall self.ValueBehaviour.set(value)
  self.component.syncComponentValidation()
  self.component.getTextInput().selectionStartIndex = value.toInt()

method get*(self: TextFieldSelEndBehaviour): Variant =
  toVariant(self.component.getTextInput().selectionEndIndex)
method set*(self: TextFieldSelEndBehaviour, value: Variant) =
  procCall self.ValueBehaviour.set(value)
  self.component.syncComponentValidation()
  self.component.getTextInput().selectionEndIndex = value.toInt()

proc registerTextFieldBehaviours*(self: TextField) =
  template reg(name: string, T: typedesc, def: Variant) =
    self.behaviours.register(name, proc(c: ComponentRoot): Behaviour =
      let b = T(); b.initBehaviour(c); b, def)
  reg("password", TextFieldPasswordBehaviour, toVariant(false))
  reg("readOnly", TextFieldReadOnlyBehaviour, toVariant(false))
  reg("maxChars", TextFieldMaxCharsBehaviour, toVariant(-1))
  reg("restrictChars", TextFieldRestrictCharsBehaviour, newVariant())
  reg("placeholder", TextFieldPlaceholderBehaviour, newVariant())
  reg("text", TextFieldTextBehaviour, newVariant())
  reg("icon", TextFieldIconBehaviour, newVariant())
  template regv(name: string, T: typedesc) =
    self.behaviours.register(name, proc(c: ComponentRoot): Behaviour =
      let b = T(value: newVariant(), previousValue: newVariant()); b.initBehaviour(c); b)
  regv("caretIndex", TextFieldCaretIndexBehaviour)
  regv("selectionStartIndex", TextFieldSelStartBehaviour)
  regv("selectionEndIndex", TextFieldSelEndBehaviour)

proc registerTextFieldEvents*(self: TextField) =
  ## Haxe TextField Events.register
  let selfRef = self
  if selfRef.getTextInput().inputData.onChangedCallback.isNil:
    selfRef.getTextInput().multiline = false
    selfRef.getTextInput().inputData.onChangedCallback = proc() =
      if not selfRef.hasClass(":empty"):
        selfRef.behaviours.set("text", toVariant(selfRef.getTextInput().text))
        selfRef.dispatch(newUIEvent(EventChange))
  selfRef.registerEvent(EventMouseDown, proc(e: MouseEvent) =
    selfRef.focus = true)
  selfRef.registerEvent(EventFocusIn, proc(e: FocusEvent) =
    selfRef.getTextInput().focus()
    validateText(selfRef, selfRef.textValue()))
  selfRef.registerEvent(EventFocusOut, proc(e: FocusEvent) =
    selfRef.getTextInput().blur()
    validateText(selfRef, selfRef.textValue()))
  selfRef.registerEvent(EventKeyUp, proc(e: KeyboardEvent) =
    if e.keyCode == 13:
      e.canceled = true
      selfRef.dispatch(newUIEvent(EventSubmit, bubble = true)))

proc initTextField*(self: TextField) =
  self.passwordVal = false
  self.originalPassword = false
  self.maxCharsVal = -1
  self.layoutFactory = proc(): Layout = newTextFieldLayout()
  self.initInteractiveComponent()
  self.addTypeClasses("TextField", "InteractiveComponent")
  discard self.createTextInput()
  self.registerTextFieldBehaviours()
  self.behaviours.applyDefaults()
  self.registerTextFieldEvents()

proc newTextField*(text: string = ""): TextField =
  result = TextField()
  result.initTextField()
  if text.len > 0: result.behaviours.set("text", toVariant(text))

# ------------------------------------------------------------------ public API
proc text*(self: TextField): string = self.behaviours.get("text").toString()
proc `text=`*(self: TextField, val: string) = self.behaviours.set("text", toVariant(val))
proc password*(self: TextField): bool = self.originalPassword
proc `password=`*(self: TextField, val: bool) = self.behaviours.set("password", toVariant(val))
proc maxChars*(self: TextField): int = self.maxCharsVal
proc `maxChars=`*(self: TextField, val: int) = self.behaviours.set("maxChars", toVariant(val))
proc restrictChars*(self: TextField): string = self.restrictCharsVal
proc `restrictChars=`*(self: TextField, val: string) = self.behaviours.set("restrictChars", toVariant(val))
proc placeholder*(self: TextField): string = self.placeholderVal
proc `placeholder=`*(self: TextField, val: string) = self.behaviours.set("placeholder", toVariant(val))
proc icon*(self: TextField): string = self.iconVal
proc `icon=`*(self: TextField, val: string) =
  self.iconVal = val
  self.behaviours.set("icon", toVariant(val))
proc caretIndex*(self: TextField): int = self.behaviours.get("caretIndex").toInt()
proc `caretIndex=`*(self: TextField, v: int) = self.behaviours.set("caretIndex", toVariant(v))
proc selectionStartIndex*(self: TextField): int = self.behaviours.get("selectionStartIndex").toInt()
proc `selectionStartIndex=`*(self: TextField, v: int) = self.behaviours.set("selectionStartIndex", toVariant(v))
proc selectionEndIndex*(self: TextField): int = self.behaviours.get("selectionEndIndex").toInt()
proc `selectionEndIndex=`*(self: TextField, v: int) = self.behaviours.set("selectionEndIndex", toVariant(v))
proc isBlank*(self: TextField): bool = self.text().strip().len == 0
