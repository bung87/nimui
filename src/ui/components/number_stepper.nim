## Numeric stepper: text field + increment/decrement buttons (port of haxe.ui.components.NumberStepper).

import std/[options, strutils, math, unicode]
import ../core/component
export component
import ../core/interactive_component
import ../components/button
import ../components/text_field
import ../geom/size as geomSize
import ../layouts/default_layout
import ../layouts/layout as layoutMod
import ../styles/style
import ../util/variant
import ../util/math_util
import ../util/string_util
import ../locale/formats
import ../locale/locale_manager as lm
import ../locale/locale_event
import ../util/timer
import ../events/action_event
import ../actions/action_type
import ../behaviours/behaviour
import ../behaviours/data_behaviour
import ../behaviours/default_behaviour
import ../events/ui_event
import ../events/mouse_event
import ../events/focus_event
export interactive_component
export default_layout
export data_behaviour

type
  NumberStepper* = ref object of InteractiveComponent
    posVal*: float
    hasPos*: bool
    stepVal*: Option[float]
    minVal*, maxVal*: Option[float]
    precisionVal*: Option[int]
    forceStep*: bool
    autoCorrect*: bool
    autoCorrectIntervalVal*: int
    autoCorrectTimer*: Timer
    decimalSeparatorVal*: Option[string]
    classicLayout*: bool

  NumberStepperStandardLayout* = ref object of DefaultLayout
  NumberStepperClassicLayout* = ref object of DefaultLayout

proc newNumberStepper*(): NumberStepper
proc newNumberStepperClassicLayout*(): NumberStepperClassicLayout = NumberStepperClassicLayout()
proc newNumberStepperStandardLayout*(): NumberStepperStandardLayout = NumberStepperStandardLayout()

proc isInScroller(c: Component): bool =
  var p = c.parentComponent
  while not p.isNil:
    if p.hasClass("scrollview") or p.hasClass("ScrollView"): return true
    p = p.parentComponent
  false

proc nsValue(c: Component): TextField = findComponent[TextField](c, "value")
proc nsDeinc(c: Component): Button = findComponent[Button](c, "deinc")
proc nsInc(c: Component): Button = findComponent[Button](c, "inc")

# ------------------------------------------------------------------ layouts
method resizeChildren*(self: NumberStepperStandardLayout) =
  let value = nsValue(self.component); let deinc = nsDeinc(self.component); let inc = nsInc(self.component)
  if value.isNil or deinc.isNil or inc.isNil: return
  let u = self.usableSize()
  deinc.height = u.height - (self.borderSize() * 2)
  value.width = u.width - (deinc.width() + inc.width())
  inc.height = u.height - (self.borderSize() * 2)

method repositionChildren*(self: NumberStepperStandardLayout) =
  let value = nsValue(self.component); let deinc = nsDeinc(self.component); let inc = nsInc(self.component)
  if value.isNil or deinc.isNil or inc.isNil: return
  deinc.left = self.paddingLeft() + self.borderSize()
  deinc.top = self.paddingTop() + self.borderSize()
  value.left = deinc.left + deinc.width()
  value.top = self.paddingTop() + self.marginTop(value)
  inc.left = value.left + value.width() - self.borderSize() - self.borderSize()
  inc.top = self.paddingTop() + self.borderSize()

method resizeChildren*(self: NumberStepperClassicLayout) =
  let value = nsValue(self.component); let deinc = nsDeinc(self.component); let inc = nsInc(self.component)
  if value.isNil or deinc.isNil or inc.isNil: return
  let u = self.usableSize()
  let uh = u.height - self.borderSize() * 2
  deinc.height = uh / 2
  value.width = u.width - deinc.width()
  inc.height = uh / 2

method repositionChildren*(self: NumberStepperClassicLayout) =
  let value = nsValue(self.component); let deinc = nsDeinc(self.component); let inc = nsInc(self.component)
  if value.isNil or deinc.isNil or inc.isNil: return
  let u = self.usableSize()
  let uh = u.height - self.borderSize() * 2
  deinc.left = u.width - deinc.width() - self.paddingRight() - self.borderSize()
  deinc.top = uh - inc.height() - self.paddingBottom() - self.borderSize() + self.marginTop(deinc) + (self.borderSize() * 2)
  value.left = self.paddingLeft()
  value.top = self.paddingTop() + self.marginTop(value)
  inc.left = u.width - deinc.width() - self.paddingRight() - self.borderSize()
  inc.top = self.paddingTop() + self.borderSize()

# ------------------------------------------------------------------ value helpers
proc decSep(ns: NumberStepper): string =
  if ns.decimalSeparatorVal.isSome: ns.decimalSeparatorVal.get() else: formats.decimalSeparator()

proc formatPos(ns: NumberStepper, v: float): string =
  var s = if ns.precisionVal.isSome and ns.precisionVal.get() > 0: padDecimal(v, ns.precisionVal.get())
          elif v == floor(v) and abs(v) < 1e15: $int64(v)
          else: $v
  s = s.replace(",", ".").replace(".", ns.decSep())
  s

proc stepOf(ns: NumberStepper): float = ns.stepVal.get(1.0)

proc validateValue(ns: NumberStepper): Option[float] =
  let value = nsValue(ns)
  var textValue = value.text()
  textValue = textValue.replace(",", ".").replace(ns.decSep(), ".")
  var valid = textValue.count('.') <= 1
  if textValue.strip().len == 0: valid = false
  var parsed = NaN
  try: parsed = parseFloat(textValue.strip())
  except ValueError: valid = false
  if parsed.isNaN: valid = false
  if ns.minVal.isSome and parsed < ns.minVal.get(): valid = false
  if ns.maxVal.isSome and parsed > ns.maxVal.get(): valid = false
  if ns.stepVal.isSome and ns.forceStep and fmodulo(parsed, ns.stepVal.get()) != 0:
    valid = false
    parsed = roundToNearest(parsed, ns.stepVal.get())
  if not valid:
    ns.addClass("invalid-value")
    return none(float)
  ns.removeClass("invalid-value")
  some(parsed)

proc incrementValue(ns: NumberStepper) =
  let value = nsValue(ns)
  let step = ns.stepOf()
  var newValue = ns.posVal
  if value.text().strip().len == 0:
    if ns.minVal.isSome: newValue = ns.minVal.get()
  else:
    newValue += step
    if ns.forceStep: newValue = roundToNearest(newValue, step)
  if ns.maxVal.isSome and newValue > ns.maxVal.get(): newValue = ns.maxVal.get()
  ns.behaviours.set("pos", toVariant(newValue))

proc deincrementValue(ns: NumberStepper) =
  let value = nsValue(ns)
  let step = ns.stepOf()
  var newValue = ns.posVal
  if value.text().strip().len == 0:
    if ns.minVal.isSome: newValue = ns.minVal.get()
  else:
    newValue -= step
    if ns.forceStep: newValue = roundToNearest(newValue, step)
  if ns.minVal.isSome and newValue < ns.minVal.get(): newValue = ns.minVal.get()
  ns.behaviours.set("pos", toVariant(newValue))

# ------------------------------------------------------------------ behaviours
type NumberStepperPosBehaviour* = ref object of DataBehaviour

method validateData*(self: NumberStepperPosBehaviour) =
  let ns = NumberStepper(self.component)
  var precise = if self.value.isNull: (if ns.minVal.isSome: ns.minVal.get() else: 0.0) else: self.value.toNumber()
  if ns.minVal.isSome: precise = max(ns.minVal.get(), precise)
  if ns.maxVal.isSome: precise = min(ns.maxVal.get(), precise)
  var wasRounded = false
  if ns.precisionVal.isSome:
    let np = math_util.round(precise, ns.precisionVal.get())
    if np != precise:
      precise = np; wasRounded = true
  ns.posVal = precise
  ns.hasPos = true
  self.value = toVariant(precise)
  let value = nsValue(ns)
  if not value.isNil:
    let caret = value.caretIndex()
    let s = ns.formatPos(precise)
    value.text = s
    value.caretIndex = (if wasRounded: s.runeLen else: caret)
  let ev = newUIEvent(EventChange)
  ev.previousValue = self.previousValue
  ev.value = self.value
  ns.dispatch(ev)

type NSFieldBehaviour* = ref object of DefaultBehaviour
  field*: string

method set*(self: NSFieldBehaviour, value: Variant) =
  procCall self.DefaultBehaviour.set(value)
  let ns = NumberStepper(self.component)
  case self.field
  of "min": ns.minVal = (if value.isNull: none(float) else: some(value.toNumber()))
  of "max": ns.maxVal = (if value.isNull: none(float) else: some(value.toNumber()))
  of "step": ns.stepVal = (if value.isNull: none(float) else: some(value.toNumber()))
  of "precision": ns.precisionVal = (if value.isNull: none(int) else: some(int(value.toNumber())))
  of "forceStep": ns.forceStep = value.toBool()
  of "autoCorrect": ns.autoCorrect = value.toBool()
  of "autoCorrectInterval": ns.autoCorrectIntervalVal = (if value.isNull: 850 else: int(value.toNumber()))
  of "decimalSeparator": ns.decimalSeparatorVal = (if value.isNull: none(string) else: some(value.toString()))
  else: discard
  if self.field in ["min", "max", "precision", "decimalSeparator"] and ns.hasPos:
    ns.behaviours.set("pos", toVariant(ns.posVal))

proc registerNumberStepperBehaviours*(self: NumberStepper) =
  proc mk(name: string): proc(c: ComponentRoot): Behaviour {.closure.} =
    result = proc(c: ComponentRoot): Behaviour =
      let b = NSFieldBehaviour(value: newVariant(), field: name); b.initBehaviour(c); b
  for f in ["min", "max", "step", "precision", "forceStep", "autoCorrect", "autoCorrectInterval", "decimalSeparator"]:
    self.behaviours.register(f, mk(f))
  self.behaviours.register("pos", proc(c: ComponentRoot): Behaviour =
    let b = NumberStepperPosBehaviour(); b.initBehaviour(c); b
  , toVariant(0.0))

# ------------------------------------------------------------------ construction
method applyStyle*(self: NumberStepper, style: Style) =
  procCall self.Component.applyStyle(style)
  if style.isNil: return
  let wantClassic = style.layout.isSome and style.layout.get() == "classic"
  if wantClassic and not self.classicLayout:
    self.classicLayout = true
    self.layout = newNumberStepperClassicLayout()
  elif not wantClassic and self.classicLayout:
    self.classicLayout = false
    self.layout = newNumberStepperStandardLayout()
  let value = nsValue(self)
  if not value.isNil:
    let cs = value.customStyle
    if cs.color != style.color or cs.fontName != style.fontName or cs.fontSize != style.fontSize or
       cs.cursor != style.cursor or cs.textAlign != style.textAlign:
      cs.color = style.color
      cs.fontName = style.fontName
      cs.fontSize = style.fontSize
      cs.cursor = style.cursor
      cs.textAlign = style.textAlign
      value.invalidateComponentStyle()

proc newNumberStepper*(): NumberStepper =
  result = NumberStepper(posVal: 0.0, forceStep: false, autoCorrectIntervalVal: 850)
  result.layoutFactory = proc(): Layout = newNumberStepperStandardLayout()
  result.initInteractiveComponent()
  result.addTypeClasses("NumberStepper", "InteractiveComponent")
  result.registerNumberStepperBehaviours()
  result.behaviours.applyDefaults()

  let value = newTextField()
  value.id = "value"
  value.addClass("stepper-value")
  value.allowFocus = false
  value.restrictChars = "0-9\\-\\.\\,"
  discard result.addComponent(value)
  let deinc = newButton()
  deinc.id = "deinc"
  deinc.addClass("stepper-deinc")
  deinc.allowFocus = false
  deinc.repeater = true
  discard result.addComponent(deinc)
  let inc = newButton()
  inc.id = "inc"
  inc.addClass("stepper-inc")
  inc.allowFocus = false
  inc.repeater = true
  discard result.addComponent(inc)

  let ns = result
  ns.registerEvent(EventClick, proc(e: MouseEvent) = ns.focus = true)
  ns.registerEvent(EventFocusIn, proc(e: FocusEvent) = nsValue(ns).getTextInput().focus())
  ns.registerEvent(EventFocusOut, proc(e: FocusEvent) = nsValue(ns).getTextInput().blur())
  ns.registerEvent(EventMouseWheel, proc(e: MouseEvent) =
    if not ns.focus() and ns.isInScroller(): return
    e.canceled = true
    ns.focus = true
    if e.delta > 0: ns.incrementValue() else: ns.deincrementValue()
  , -10)
  proc onAutoCorrectTimer() =
    ## Haxe Builder.onAutoCorrectTimer
    if not ns.autoCorrectTimer.isNil:
      ns.autoCorrectTimer.stop(); ns.autoCorrectTimer = nil
    if ns.isDisposed: return
    let vf = nsValue(ns)
    if vf.isNil: return
    var parsed = NaN
    try: parsed = parseFloat(vf.text().replace(",", ".").replace(ns.decSep(), ".").strip())
    except ValueError: discard
    if parsed.isNaN: parsed = ns.posVal
    if ns.minVal.isSome and parsed < ns.minVal.get(): parsed = ns.minVal.get()
    if ns.maxVal.isSome and parsed > ns.maxVal.get(): parsed = ns.maxVal.get()
    if ns.stepVal.isSome and ns.forceStep and fmodulo(parsed, ns.stepVal.get()) != 0:
      parsed = roundToNearest(parsed, ns.stepVal.get())
    ns.behaviours.set("pos", toVariant(parsed))
    ns.removeClass("invalid-value")
    vf.text = ns.formatPos(parsed)
  value.registerEvent(EventChange, proc(e: UIEvent) =
    if ns.autoCorrect:
      if not ns.autoCorrectTimer.isNil:
        ns.autoCorrectTimer.stop(); ns.autoCorrectTimer = nil
      discard ns.validateValue()
      ns.autoCorrectTimer = newTimer(ns.autoCorrectIntervalVal, onAutoCorrectTimer)
    else:
      let nv = ns.validateValue()
      if nv.isSome: ns.behaviours.set("pos", toVariant(nv.get())))
  ns.registerEvent(EventActionStart, proc(e: ActionEvent) =
    case e.action
    of ActionType.Down:
      ns.deincrementValue(); e.repeater = true
    of ActionType.Up:
      ns.incrementValue(); e.repeater = true
    else: discard)
  var localeListener: proc(e: UIEvent) {.closure.}
  localeListener = proc(e: UIEvent) =
    ## Haxe Builder.onLocaleChanged: re-format the shown value with the new decimal separator
    if ns.isDisposed:
      lm.instance().unregisterEvent(EventLocaleChanged, localeListener)
      return
    let vf = nsValue(ns)
    if vf.isNil: return
    let caret = vf.caretIndex()
    vf.text = ns.formatPos(ns.posVal)
    vf.caretIndex = caret
  lm.instance().registerEvent(EventLocaleChanged, localeListener)
  deinc.registerEvent(EventClick, proc(e: MouseEvent) =
    ns.focus = true
    ns.deincrementValue())
  inc.registerEvent(EventClick, proc(e: MouseEvent) =
    ns.focus = true
    ns.incrementValue())

# ------------------------------------------------------------------ public API
proc pos*(self: NumberStepper): float = self.posVal
proc `pos=`*(self: NumberStepper, val: float) = self.behaviours.set("pos", toVariant(val))
proc min*(self: NumberStepper): Option[float] = self.minVal
proc max*(self: NumberStepper): Option[float] = self.maxVal
proc `min=`*(self: NumberStepper, v: float) = self.behaviours.set("min", toVariant(v))
proc `max=`*(self: NumberStepper, v: float) = self.behaviours.set("max", toVariant(v))
proc step*(self: NumberStepper): float = self.stepOf()
proc `step=`*(self: NumberStepper, v: float) = self.behaviours.set("step", toVariant(v))
proc precision*(self: NumberStepper): Option[int] = self.precisionVal
proc `precision=`*(self: NumberStepper, v: int) = self.behaviours.set("precision", toVariant(v))
proc decimalSeparator*(self: NumberStepper): string = self.decSep()
proc `decimalSeparator=`*(self: NumberStepper, v: string) = self.behaviours.set("decimalSeparator", toVariant(v))
proc increment*(self: NumberStepper) = self.incrementValue()
proc deincrement*(self: NumberStepper) = self.deincrementValue()
