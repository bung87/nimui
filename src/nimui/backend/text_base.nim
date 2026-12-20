## TextBase: state, invalidation pipeline and accessors shared by TextDisplay and TextInput
## (port of haxe.ui.backend.TextBase + the pipeline from haxe.ui.core.TextDisplay).

import ./backend_select
import std/options
when not rendererDom:
  import pixie
import ../core/component_base
import ../validation/invalidation_flags
import ../assets/font_info
import ../styles/style
import ../toolkit_assets

# ---- overridable implementation hooks -------------------------------------
method validateData*(self: TextBase) {.base.} = discard
method validateStyle*(self: TextBase): bool {.base.} = false
method validatePosition*(self: TextBase) {.base.} = discard
method validateDisplay*(self: TextBase) {.base.} = discard
method measureText*(self: TextBase) {.base.} = discard
method focus*(self: TextBase) {.base.} = discard
method blur*(self: TextBase) {.base.} = discard
when not rendererDom:
  method renderTo*(self: TextBase, target: pixie.Image, x, y: float, opacity: float = 1.0) {.base.} = discard
method dispose*(self: TextBase) {.base.} =
  self.parentComponent = nil

# ---- invalidation ----------------------------------------------------------
proc isComponentInvalid*(self: TextBase, flag: InvalidationFlag = InvalidationFlag.All): bool =
  if self.isAllInvalid: return true
  if flag == InvalidationFlag.All: return self.invFlags != {}
  flag in self.invFlags

proc invalidateComponent*(self: TextBase, flag: InvalidationFlag = InvalidationFlag.All) =
  if self.parentComponent.isNil: return
  # Haxe: TextDisplay posts TEXT_DISPLAY, TextInput posts TEXT_INPUT -- the parent validates only the flagged one
  # (posting TextDisplay for an input left e.g. scroll-position syncs of a TextArea unvalidated)
  let parentFlag = if self of TextInput: InvalidationFlag.TextInput else: InvalidationFlag.TextDisplay
  if flag == InvalidationFlag.All:
    self.isAllInvalid = true
    self.parentComponent.invalidateComponent(parentFlag)
  elif flag notin self.invFlags:
    self.invFlags.incl flag
    self.parentComponent.invalidateComponent(parentFlag)

proc validateComponentInternal(self: TextBase) =
  let dataInvalid = self.isComponentInvalid(InvalidationFlag.Data)
  let styleInvalid = self.isComponentInvalid(InvalidationFlag.Style)
  let positionInvalid = self.isComponentInvalid(InvalidationFlag.Position)
  let displayInvalid = self.isComponentInvalid(InvalidationFlag.Display)
  var measureInvalid = self.isComponentInvalid(InvalidationFlag.Measure)
  if dataInvalid: self.validateData()
  if styleInvalid: measureInvalid = self.validateStyle() or measureInvalid
  if positionInvalid or styleInvalid: self.validatePosition()
  if displayInvalid: self.validateDisplay()
  if dataInvalid or displayInvalid or measureInvalid:
    let oldW = self.textWidthVal
    let oldH = self.textHeightVal
    self.measureText()
    if self.textWidthVal != oldW or self.textHeightVal != oldH:
      if not self.parentComponent.isNil:
        self.parentComponent.invalidateComponent(InvalidationFlag.Layout)

proc validateComponent*(self: TextBase) =
  if self.isValidating or not self.isComponentInvalid(): return
  self.isValidating = true
  self.validateComponentInternal()
  self.invFlags = {}
  self.isAllInvalid = false
  self.isValidating = false

# ---- properties ---------------------------------------------------------------
proc id*(self: TextBase): string =
  if self.parentComponent.isNil: "" else: self.parentComponent.id & "_textdisplay"

proc textStyle*(self: TextBase): Style {.inline.} = self.textStyleVal
proc `textStyle=`*(self: TextBase, value: Style) =
  if value.isNil: return
  let oldName = if self.textStyleVal.isNil: none(string) else: self.textStyleVal.fontName
  let fontChanged = (value.fontName.isSome and self.textStyleVal.isNil) or
                    (not self.textStyleVal.isNil and value.fontName != oldName)
  if fontChanged and value.fontName.isSome:
    toolkit_assets.instance().getFont(value.fontName.get(), proc(info: FontInfo) =
      self.fontInfo = info
      self.invalidateComponent(InvalidationFlag.Style)
      if not self.parentComponent.isNil:
        self.parentComponent.invalidateComponent(InvalidationFlag.Style))
  else:
    self.invalidateComponent(InvalidationFlag.Style)
  self.textStyleVal = value

proc text*(self: TextBase): string {.inline.} = self.textVal
proc `text=`*(self: TextBase, value: string) =
  if value == self.textVal: return
  self.textVal = value
  self.invalidateComponent(InvalidationFlag.Data)

proc left*(self: TextBase): float {.inline.} = self.leftVal
proc `left=`*(self: TextBase, v: float) =
  if v == self.leftVal: return
  self.invalidateComponent(InvalidationFlag.Position)
  self.leftVal = v
proc top*(self: TextBase): float {.inline.} = self.topVal
proc `top=`*(self: TextBase, v: float) =
  if v == self.topVal: return
  self.invalidateComponent(InvalidationFlag.Position)
  self.topVal = v
proc width*(self: TextBase): float {.inline.} = self.widthVal
proc `width=`*(self: TextBase, v: float) =
  if v == self.widthVal: return
  self.invalidateComponent(InvalidationFlag.Display)
  self.widthVal = v
proc height*(self: TextBase): float {.inline.} = self.heightVal
proc `height=`*(self: TextBase, v: float) =
  if v == self.heightVal: return
  self.invalidateComponent(InvalidationFlag.Display)
  self.heightVal = v

proc textWidth*(self: TextBase): float =
  if self.textVal.len == 0: return 0
  if self.isComponentInvalid(): self.validateComponent()
  self.textWidthVal
proc textHeight*(self: TextBase): float =
  if self.isComponentInvalid(): self.validateComponent()
  self.textHeightVal

proc multiline*(self: TextBase): bool {.inline.} = self.displayData.multiline
proc `multiline=`*(self: TextBase, v: bool) =
  if v == self.displayData.multiline: return
  self.invalidateComponent(InvalidationFlag.Style)
  self.displayData.multiline = v
proc wordWrap*(self: TextBase): bool {.inline.} = self.displayData.wordWrap
proc `wordWrap=`*(self: TextBase, v: bool) =
  if v == self.displayData.wordWrap: return
  self.invalidateComponent(InvalidationFlag.Style)
  self.displayData.wordWrap = v
proc selectable*(self: TextBase): bool {.inline.} = self.displayData.selectable
proc `selectable=`*(self: TextBase, v: bool) =
  if v == self.displayData.selectable: return
  self.displayData.selectable = v
  self.invalidateComponent(InvalidationFlag.Style)

proc password*(self: TextBase): bool {.inline.} = self.inputData.password
proc `password=`*(self: TextBase, v: bool) =
  if v == self.inputData.password: return
  self.invalidateComponent(InvalidationFlag.Style)
  self.inputData.password = v

proc readOnly*(self: TextBase): bool {.inline.} = self.inputData.readOnly
proc `readOnly=`*(self: TextBase, v: bool) =
  if v == self.inputData.readOnly: return
  self.invalidateComponent(InvalidationFlag.Style)
  self.inputData.readOnly = v

proc newTextBaseState*(): TextBase =
  TextBase(depth: -1, implFontSize: 14.0, implColor: -1, implBackgroundColor: -1)
