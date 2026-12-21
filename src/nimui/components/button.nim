## Push button component supporting icons, toggle modes, repeat intervals, and radio groups.

import std/[options, tables, strutils]
import ../locale/locale_manager
import ../core/component
export component
import ../core/interactive_component
import ../core/item_renderer
import ../containers/box
import ../components/label
import ../components/image
import ../geom/size as geomSize
import ../layouts/default_layout
import ../styles/style
import ../util/variant
import ../util/timer
import ../events/ui_event
import ../events/mouse_event
import ../core/screen
import ../actions/action_type
import ../events/action_event
import ../behaviours/behaviour
import ../behaviours/data_behaviour
import ../behaviours/default_behaviour
import ./button_groups
export interactive_component
export default_layout
export data_behaviour

type
  Button* = ref object of InteractiveComponent
    iconPosition*: string
    textAlign*: string
    repeater*: bool
    repeatInterval*: int
    easeInRepeater*: bool
    remainPressed*: bool
    recursiveStyling*: bool
    componentGroupVal: string
    evDown, evRepeater: bool
    evRepeatInterval: int
    evRepeatTimer: Timer
    evOver, evOut, evDownFn, evUp, evClick: proc(e: MouseEvent) {.closure.}
    evMove: proc(e: UIEvent) {.closure.}
    evActionStart, evActionEnd: proc(e: ActionEvent) {.closure.}
    toggle*: bool
    noSelectedChange*: bool   ## DropDown: toggling `selected` must not dispatch Change

  ButtonLayout* = ref object of DefaultLayout

proc newButton*(text: string = "", iconResource: Variant = newVariant()): Button

# Layout (port of haxe.ui.components.ButtonLayout)
# --- forward declarations (auto) ---
method resizeChildren*(self: ButtonLayout)
method repositionChildren*(self: ButtonLayout)
proc selected*(self: Button): bool {.inline.}
proc `selected=`*(self: Button, value: bool)
proc newButtonLayout*(): ButtonLayout =
  ButtonLayout()

proc blIconPosition(self: ButtonLayout): string =
  if self.component.style.isNil or self.component.style.iconPosition.isNone: "left"
  else: self.component.style.iconPosition.get()

proc blTextAlign(self: ButtonLayout): string =
  if self.component.style.isNil or self.component.style.textAlign.isNone: "center"
  else: self.component.style.textAlign.get()

proc blIcon(self: ButtonLayout): Image =
  result = findComponent[Image](self.component, "button-icon", false)
  if not result.isNil and result.hidden: result = nil

proc blLabel(self: ButtonLayout): Label =
  findComponent[Label](self.component, "", false)

proc sInt(v: float): float = float(int(v))

method resizeChildren*(self: ButtonLayout) =
  procCall self.DefaultLayout.resizeChildren()
  let c = self.component
  if not c.autoWidth:
    let lbl = blLabel(self)
    let ucx = self.usableSize().width
    if not lbl.isNil:
      if lbl.width() > 0 and c.componentWidth() > 0 and ucx > 0 and lbl.width() >= ucx:
        lbl.width = ucx
      elif lbl.width() > 0 and c.componentWidth() > 0 and ucx > 0:
        let aw = lbl.layout.calcAutoWidth()
        if aw > lbl.width(): lbl.width = aw
    let ir = findComponent[ItemRenderer](c, "")
    if not ir.isNil: ir.width = ucx
  if not c.autoHeight:
    let icon = blIcon(self)
    let ucy = self.usableSize().height
    if not icon.isNil:
      if icon.height() > 0 and ucy > 0 and icon.height() > ucy:
        let ratio = icon.width() / icon.height()
        icon.height = ucy
        icon.width = ucy * ratio

method usableSize*(self: ButtonLayout): Size =
  result = procCall self.DefaultLayout.usableSize()
  let icon = blIcon(self)
  let ip = self.blIconPosition()
  var w = result.width
  if not icon.isNil and ip in ["far-right", "far-left", "center-left", "center-right"] and self.blTextAlign() == "center":
    w -= icon.width() * 2 + self.horizontalSpacing()
  elif not icon.isNil and ip in ["far-right", "far-left", "left", "right", "center-left", "center-right"]:
    w -= icon.width() + self.horizontalSpacing()
  result = newSize(w, result.height)

proc isIconRelevant(self: ButtonLayout): bool =
  let icon = findComponent[Image](self.component, "button-icon", false)
  not icon.isNil and not icon.hidden and icon.componentWidth() != 0 and icon.componentHeight() != 0 and
    self.blIconPosition() in ["far-right", "far-left", "left", "right", "center-right", "center-left"]

method calcAutoSize*(self: ButtonLayout, exclusions: seq[Component] = @[]): Size =
  var excl: seq[Component]
  let ir = findComponent[ItemRenderer](self.component, "")
  var icon = findComponent[Image](self.component, "button-icon", false)
  if not icon.isNil and icon.hidden: icon = nil
  let relevant = self.isIconRelevant()
  if not ir.isNil and relevant: excl.add icon
  var size = procCall self.DefaultLayout.calcAutoSize(excl)
  var w = size.width
  if not ir.isNil and relevant:
    w += icon.width() + self.horizontalSpacing()
  if ir.isNil and relevant:
    let label = blLabel(self)
    let ip = self.blIconPosition()
    if not label.isNil and self.blTextAlign() == "center" and (ip == "center-right" or ip == "center-left"):
      if icon.componentWidth() != 0: w += icon.componentWidth() + self.horizontalSpacing()
  newSize(w, size.height)

proc getTextAlignPos(self: ButtonLayout, label: Label): float =
  let c = self.component
  case self.blTextAlign()
  of "left": self.marginLeft(label) - self.marginRight(label) + self.paddingLeft()
  of "right": c.componentWidth() - label.componentWidth() - self.marginRight(label) + self.marginLeft(label) - self.paddingRight()
  else: sInt((c.componentWidth() / 2) - (label.componentWidth() / 2)) + self.marginLeft(label) - self.marginRight(label)

proc calcLabelPositionTop(self: ButtonLayout): float =
  let c = self.component
  let label = blLabel(self)
  let icon = blIcon(self)
  if not label.isNil and (icon.isNil or icon.componentWidth() == 0 or icon.componentHeight() == 0):
    return sInt((c.componentHeight() / 2) - (label.componentHeight() / 2)) + self.marginTop(label) - self.marginBottom(label)
  let ip = self.blIconPosition()
  if ip == "top" or ip == "bottom":
    let cy = label.componentHeight() + icon.componentHeight() + self.verticalSpacing()
    var y = sInt((c.componentHeight() / 2) - (cy / 2))
    if ip == "bottom":
      return y + self.marginTop(label) - self.marginBottom(label)
    y += self.verticalSpacing() + icon.componentHeight()
    return y + self.marginTop(label) - self.marginBottom(label)
  sInt((c.componentHeight() / 2) - (label.componentHeight() / 2)) + self.marginTop(label) - self.marginBottom(label)

proc calcIconPositionTop(self: ButtonLayout): float =
  let c = self.component
  let icon = blIcon(self)
  let label = blLabel(self)
  if label.isNil and not icon.isNil:
    return sInt((c.componentHeight() / 2) - (icon.componentHeight() / 2)) + self.marginTop(icon) - self.marginBottom(icon)
  let ip = self.blIconPosition()
  if ip == "top" or ip == "bottom":
    let cy = label.componentHeight() + icon.componentHeight() + self.verticalSpacing()
    var y = sInt((c.componentHeight() / 2) - (cy / 2))
    if ip == "bottom":
      y += self.verticalSpacing() + label.componentHeight()
      return y + self.marginTop(icon) - self.marginBottom(icon)
    return y + self.marginTop(icon) - self.marginBottom(icon)
  sInt((c.componentHeight() / 2) - (icon.componentHeight() / 2)) + self.marginTop(icon) - self.marginBottom(icon)

proc calcLabelPositionLeft(self: ButtonLayout): float =
  let c = self.component
  let label = blLabel(self)
  let icon = blIcon(self)
  let ta = self.blTextAlign()
  let ip = self.blIconPosition()
  let mlr = self.marginLeft(label) - self.marginRight(label)
  if not label.isNil and (icon.isNil or icon.componentWidth() == 0 or icon.componentHeight() == 0):
    if c.autoWidth: return mlr + self.paddingLeft()
    return self.getTextAlignPos(label)
  if c.autoWidth:
    if ip == "right" or ip == "far-right" or (ip == "center-right" and ta != "center"):
      return self.paddingLeft() + mlr
    elif ip == "left" or ip == "center-left" or ip == "far-left" or (ip == "center-right" and ta == "center"):
      var x = self.paddingLeft()
      if icon.componentWidth() != 0: x += icon.componentWidth() + self.horizontalSpacing()
      return x + mlr
  if ta == "right":
    if ip in ["right", "center-right", "far-right"]:
      var x = c.componentWidth() - label.componentWidth()
      if icon.componentWidth() != 0: x -= icon.componentWidth() + self.horizontalSpacing()
      return x - self.paddingRight() + mlr
    elif ip in ["left", "center-left", "far-left"]:
      return c.componentWidth() - label.componentWidth() + mlr - self.paddingRight()
  if ta == "left":
    if ip in ["left", "center-left", "far-left"]:
      var x = self.paddingLeft()
      if icon.componentWidth() != 0: x += icon.componentWidth() + self.horizontalSpacing()
      return x + mlr
    elif ip in ["right", "center-right", "far-right"]:
      return self.paddingLeft() + mlr
  if ip == "left" or ip == "right":
    let cx = label.componentWidth() + icon.componentWidth() + self.horizontalSpacing()
    var x = sInt((c.componentWidth() / 2) - (cx / 2))
    if ip == "left": x += self.horizontalSpacing() + icon.componentWidth()
    return x + mlr
  self.getTextAlignPos(label)

proc calcIconPositionLeft(self: ButtonLayout, labelLeft: float = 0): float =
  let c = self.component
  let icon = blIcon(self)
  let label = blLabel(self)
  let ta = self.blTextAlign()
  let ip = self.blIconPosition()
  let mlr = self.marginLeft(icon) - self.marginRight(icon)
  if label.isNil and not icon.isNil:
    if c.style.isNil or c.style.iconPosition.isNone:
      return sInt((c.componentWidth() / 2) - (icon.componentWidth() / 2)) + mlr
    elif ip == "far-right" or ip == "right":
      return (c.componentWidth() - icon.componentWidth() - self.paddingRight()) + mlr
    elif ip == "far-left" or ip == "left":
      return self.paddingLeft() + mlr
    else:
      return sInt((c.componentWidth() / 2) - (icon.componentWidth() / 2)) + mlr
  if c.autoWidth:
    if ip == "center-right" and ta == "center":
      return self.paddingLeft() + label.componentWidth() + 2 * self.horizontalSpacing() + mlr + icon.componentWidth()
    if ip == "right" or ip == "center-right" or ip == "far-right":
      return self.paddingLeft() + label.componentWidth() + self.horizontalSpacing() + mlr
    elif ip == "left" or ip == "center-left" or ip == "far-left":
      return self.paddingLeft() + mlr
  if ip == "bottom" or ip == "top":
    return sInt((c.componentWidth() / 2) - (icon.componentWidth() / 2)) + mlr
  if ip == "far-left": return self.paddingLeft() + mlr
  if ip == "far-right": return c.componentWidth() - self.paddingRight() - icon.componentWidth() + mlr
  if ta == "right":
    if ip == "right" or ip == "center-right":
      var x = c.componentWidth()
      if icon.componentWidth() != 0: x -= icon.componentWidth()
      return x - self.paddingRight() + mlr
    elif ip == "left" or ip == "center-left":
      var x = c.componentWidth() - label.componentWidth()
      if icon.componentWidth() != 0: x -= icon.componentWidth() + self.horizontalSpacing()
      return x - self.paddingRight() + mlr
  if ta == "left":
    if ip == "left" or ip == "center-left":
      return self.paddingLeft() + mlr
    elif ip == "right" or ip == "center-right":
      return labelLeft + label.componentWidth() + self.horizontalSpacing() + mlr
  if ta == "center":
    if ip == "left" or ip == "right":
      let cx = label.componentWidth() + icon.componentWidth() + self.horizontalSpacing()
      var x = sInt((c.componentWidth() / 2) - (cx / 2))
      if ip == "right": x += self.horizontalSpacing() + label.componentWidth()
      return x + mlr
    if ip == "center-right":
      return labelLeft + label.componentWidth() + self.horizontalSpacing() + mlr
    if ip == "center-left":
      return labelLeft - self.horizontalSpacing() - icon.componentWidth() + mlr
  0.0

method repositionChildren*(self: ButtonLayout) =
  procCall self.DefaultLayout.repositionChildren()
  var label = blLabel(self)
  if not label.isNil and label.hidden: label = nil
  let icon = blIcon(self)
  if not label.isNil and label.componentWidth() != 0 and label.componentHeight() != 0:
    label.top = self.calcLabelPositionTop()
    label.left = self.calcLabelPositionLeft()
  if not icon.isNil and icon.componentWidth() != 0 and icon.componentHeight() != 0:
    if not label.isNil: icon.left = self.calcIconPositionLeft(label.left)
    else: icon.left = self.calcIconPositionLeft()
    icon.top = self.calcIconPositionTop()

# Behaviours
type
  ButtonSelectedBehaviour* = ref object of DataBehaviour

method validateData*(self: ButtonSelectedBehaviour) =
  let btn = Button(self.component)
  if not btn.toggle: return
  button_groups.instance().setSelection(btn, self.value.toBool())
  if self.value.toBool():
    btn.addClass(":down", true)
  else:
    btn.removeClass(":down", true)
  if not btn.noSelectedChange: btn.dispatch(newUIEvent(EventChange))

type
  ButtonTextBehaviour* = ref object of DataBehaviour

method validateData*(self: ButtonTextBehaviour) =
  var lbl = findComponent[Label](self.component, "")
  if lbl.isNil:
    lbl = newLabel()
    lbl.id = "button-label"
    lbl.addClass("label")
    discard self.component.addComponent(lbl)
  lbl.text = localizeText(self.value.toString())

type
  ButtonIconBehaviour* = ref object of DataBehaviour

method validateData*(self: ButtonIconBehaviour) =
  var ico = findComponent[Image](self.component, "button-icon")
  if self.value.isNull or (not self.value.isComponent and self.value.toString().len == 0):
    if not ico.isNil:
      discard self.component.removeComponent(ico)
    return

  if ico.isNil:
    ico = newImage()
    ico.id = "button-icon"
    ico.addClass("icon")
    discard self.component.addComponentAt(ico, 0)
  ico.resource = self.value


proc initialInterval(b: Button): int =
  if b.easeInRepeater: b.repeatInterval * 2 else: b.repeatInterval

proc btnOnRepeatTimer(b: Button) =
  if b.hasClass(":hover") and b.evDown:
    b.dispatch(newMouseEvent(EventClick))

proc btnOnMouseUp(b: Button, e: MouseEvent) =
  b.evDown = false
  b.evRepeater = false
  b.evRepeatInterval = b.initialInterval()
  screen.instance().unregisterEvent(EventMouseUp, b.evUp)
  if b.toggle: return
  b.removeClass(":down", true, b.recursiveStyling)
  let over = b.hitTest(e.screenX, e.screenY)
  if not e.touchEvent and over:
    b.addClass(":hover", true, b.recursiveStyling)
  elif not over:
    b.removeClass(":hover", true, b.recursiveStyling)
  if not b.evRepeatTimer.isNil:
    b.evRepeatTimer.stop(); b.evRepeatTimer = nil

proc btnOnMouseDown(b: Button, e: MouseEvent) =
  b.focus = true
  if b.repeater and b.evRepeatInterval == 0:
    b.evRepeatInterval = b.initialInterval()
  b.evDown = true
  b.addClass(":down", true, b.recursiveStyling)
  screen.instance().registerEvent(EventMouseUp, b.evUp)
  if b.evRepeater and b.evRepeatInterval == b.repeatInterval:
    b.evRepeatTimer = newTimer(b.evRepeatInterval, proc() = b.btnOnRepeatTimer())
  elif b.repeater:
    if not b.evRepeatTimer.isNil:
      b.evRepeatTimer.stop(); b.evRepeatTimer = nil
    discard delay(proc() =
      if b.evRepeater and b.evRepeatTimer.isNil:
        if b.easeInRepeater and b.evRepeatInterval > b.repeatInterval:
          b.evRepeatInterval = int(float(b.evRepeatInterval) - float(b.evRepeatInterval - b.repeatInterval) / 2.0)
          b.btnOnRepeatTimer()
        b.btnOnMouseDown(e)
    , b.evRepeatInterval)
  b.evRepeater = b.repeater

proc btnPress(b: Button) =
  b.evDown = true
  b.addClass(":down", true, b.recursiveStyling)

proc btnRelease(b: Button) =
  if b.evDown:
    b.evDown = false
    if b.toggle:
      b.selected = not b.selected
      b.dispatch(newMouseEvent(EventClick))
    else:
      b.removeClass(":down", true, b.recursiveStyling)
      b.dispatch(newMouseEvent(EventClick))

proc registerButtonEvents*(self: Button) =
  ## faithful port of Haxe ButtonEvents.register (idempotent)
  let b = self
  if b.evOver.isNil:
    b.evOver = proc(e: MouseEvent) =
      if b.toggle and b.hasClass(":down"): return
      if not e.buttonDown or not b.evDown: b.addClass(":hover", true, b.recursiveStyling)
      else: b.addClass(":down", true, b.recursiveStyling)
    b.evOut = proc(e: MouseEvent) =
      # :down is kept for a selected toggle button (that is its pressed look), but :hover
      # must always track the pointer or it sticks to menubar buttons after switching menus
      if not (b.toggle and b.selected) and not b.remainPressed: b.removeClass(":down", true, b.recursiveStyling)
      b.removeClass(":hover", true, b.recursiveStyling)
    b.evDownFn = proc(e: MouseEvent) = b.btnOnMouseDown(e)
    b.evUp = proc(e: MouseEvent) = b.btnOnMouseUp(e)
    b.evMove = proc(e: UIEvent) =
      let scr = screen.instance()
      if scr.currentMouseX.isSome and scr.currentMouseY.isSome:
        if b.hitTest(scr.currentMouseX.get(), scr.currentMouseY.get()):
          b.addClass(":hover", true, b.recursiveStyling)
        else:
          b.removeClass(":hover", true, b.recursiveStyling)
    b.evClick = proc(e: MouseEvent) =
      if not b.toggle: return            # Haxe registers this handler only for toggle buttons
      b.selected = not b.selected
      if not b.selected: b.removeClass(":down", true, b.recursiveStyling)
      if b.hitTest(e.screenX, e.screenY): b.addClass(":hover", true, b.recursiveStyling)
    b.evActionStart = proc(e: ActionEvent) =
      if e.action in {ActionType.Press, ActionType.Confirm}:
        if b.repeater:
          if b.evRepeatInterval == 0: b.evRepeatInterval = b.initialInterval()
          b.actionRepeatInterval = b.evRepeatInterval
          e.repeater = true
        b.btnPress()
        if b.repeater:
          b.dispatch(newMouseEvent(EventClick))
          if b.evRepeatInterval > b.repeatInterval:
            b.evRepeatInterval = int(float(b.evRepeatInterval) - float(b.evRepeatInterval - b.repeatInterval) / 2.0)
    b.evActionEnd = proc(e: ActionEvent) =
      if e.action in {ActionType.Press, ActionType.Confirm}:
        b.btnRelease()
        b.evRepeatInterval = 0
  if not b.hasEvent(EventMouseOver, b.evOver): b.registerEvent(EventMouseOver, b.evOver)
  if not b.hasEvent(EventMouseOut, b.evOut): b.registerEvent(EventMouseOut, b.evOut)
  if not b.hasEvent(EventMouseDown, b.evDownFn): b.registerEvent(EventMouseDown, b.evDownFn)
  if not b.hasEvent(EventMove, b.evMove): b.registerEvent(EventMove, b.evMove)
  if not b.hasEvent(EventActionStart, b.evActionStart): b.registerEvent(EventActionStart, b.evActionStart)
  if not b.hasEvent(EventActionEnd, b.evActionEnd): b.registerEvent(EventActionEnd, b.evActionEnd)
  if not b.hasEvent(EventClick, b.evClick): b.registerEvent(EventClick, b.evClick, 100)   # Priority.HIGH

proc setupButton*(self: Button, layoutFactory: LayoutFactory, typeNames: varargs[string]) =
  ## shared Button construction (layout, behaviours, hover/down/click state); used by subclasses
  self.layoutFactory = layoutFactory
  self.initInteractiveComponent()
  self.addTypeClasses(typeNames)

  self.behaviours.register("selected", proc(c: ComponentRoot): Behaviour =
    let b = ButtonSelectedBehaviour()
    b.initBehaviour(c)
    b
  )
  self.behaviours.register("text", proc(c: ComponentRoot): Behaviour =
    let b = ButtonTextBehaviour()
    b.initBehaviour(c)
    b
  )
  self.behaviours.register("icon", proc(c: ComponentRoot): Behaviour =
    let b = ButtonIconBehaviour()
    b.initBehaviour(c)
    b
  )

  self.recursiveStyling = true
  registerButtonEvents(self)

proc newButton*(text: string = "", iconResource: Variant = newVariant()): Button =
  result = Button(
    iconPosition: "left",
    textAlign: "center",
    repeater: false,
    repeatInterval: 100,
    easeInRepeater: false,
    remainPressed: false,
    toggle: false,
  )
  result.setupButton(proc(): Layout = newButtonLayout(), "Button", "InteractiveComponent")

  if text.len > 0: result.text = text
  if not iconResource.isNull: result.behaviours.set("icon", iconResource)

method applyStyle*(self: Button, style: Style) =
  ## style `icon:` (e.g. accordion/tab arrows) is shown through the icon behaviour
  procCall self.Component.applyStyle(style)
  if not style.isNil and not style.icon.isNull:
    self.behaviours.set("icon", style.icon)

proc selected*(self: Button): bool {.inline.} =
  self.behaviours.get("selected").toBool()

proc `selected=`*(self: Button, value: bool) =
  self.behaviours.set("selected", toVariant(value))

proc componentGroup*(self: Button): string {.inline.} = self.componentGroupVal
proc `componentGroup=`*(self: Button, value: string) =
  ## Haxe Button GroupBehaviour: leave the previous group, join the new one
  if self.componentGroupVal.len > 0 and self.componentGroupVal != value:
    button_groups.instance().remove(self.componentGroupVal, self)
  self.componentGroupVal = value
  if value.len > 0: button_groups.instance().add(value, self)
