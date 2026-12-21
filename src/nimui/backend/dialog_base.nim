## Modal dialog base container featuring draggable title bar, action footers, and viewport centering.

import std/[options, math, strutils]
import ../core/component
export component
import ../core/screen
import ../containers/box
import ../containers/vbox
import ../containers/hbox
import ../components/label
import ../components/image
import ../components/button
import ../containers/dialogs/dialog_button
import ../geom/rectangle
import ../layouts/default_layout
import ../layouts/vertical_layout
import ../layouts/layout as layoutMod
import ../call_later
import ../dragdrop/drag_manager
import ../macros/draggable_macros
import ../geom/size as geomSize
import ../events/ui_event
import ../events/mouse_event
import ../events/event_type
export box
export ui_event

type
  DialogEvent* = ref object of UIEvent
    button*: DialogButton

proc newDialogEvent*(eventType: string, btn: DialogButton = DialogButtonNone): DialogEvent =
  result = DialogEvent(`type`: eventType, bubble: true, button: btn)

method clone*(self: DialogEvent): UIEvent =
  let c = newDialogEvent(self.`type`, self.button)
  c.targetRef = self.targetRef
  c.bubble = self.bubble
  c.data = self.data
  c

let EventDialogClosed* = eventType[DialogEvent]("dialogClosed")

type
  DialogBase* = ref object of Box
    modal*: bool
    autoCenterDialog*: bool
    buttons*: DialogButton
    centerDialog*: bool
    selectedButton*: DialogButton
    defaultButton*: string
    validateDialogHook*: proc(button: DialogButton, done: proc(valid: bool) {.closure.}) {.closure.}  ## Haxe: override validateDialog
    dialogParent*: Component
    destroyOnClose*: bool
    autoSizeDialog: bool
    buttonsCreated: bool
    forcedLeft, forcedTop: Option[float]
    shown: bool

    overlay*: Component
    dialogContainer*: VBox
    dialogTitle*: HBox
    dialogTitleLabel*: Label
    dialogCloseButton*: Image
    dialogContent*: VBox
    dialogFooterContainer*: Box
    dialogFooter*: HBox
    screenResizeCb, parentResizeCb: proc(e: UIEvent) {.closure.}

makeDraggable(DialogBase)

proc hideDialog*(self: DialogBase, button: DialogButton)
proc centerDialogComponent*(self: DialogBase, validate: bool = true)

proc closable*(self: DialogBase): bool {.inline.} = not self.dialogCloseButton.hidden
proc `closable=`*(self: DialogBase, val: bool) =
  if val: self.dialogCloseButton.show() else: self.dialogCloseButton.hide()

proc title*(self: DialogBase): string {.inline.} = self.dialogTitleLabel.text
proc `title=`*(self: DialogBase, val: string) = self.dialogTitleLabel.text = val

proc addFooterComponent*(self: DialogBase, c: Component) =
  self.dialogFooterContainer.show()
  discard self.dialogFooter.addComponent(c)

proc autoSizeToContent(self: DialogBase) =
  if self.dialogFooter.width() <= 0 or self.dialogFooterContainer.width() <= 0 or not self.autoSizeDialog: return
  let cx = max(self.dialogFooter.width(), self.dialogContent.width())
  let offset = self.layout.paddingLeft() + self.layout.paddingRight()
  var recenter = false
  if cx > 0 and cx != self.width() + offset:
    self.width = cx + offset
    recenter = true
  if self.dialogFooterContainer.width() != self.width() - offset:
    self.dialogFooterContainer.width = self.width() - offset
  if recenter and self.autoCenterDialog: self.centerDialogComponent(false)

proc initDialogBase*(self: DialogBase) =
  self.initComponent("DialogBase", "Box")
  self.modal = true
  self.autoCenterDialog = true
  self.centerDialog = true
  self.buttons = DialogButtonNone
  self.selectedButton = DialogButtonNone
  self.destroyOnClose = true
  self.hidden = true

  self.dialogContainer = newVBox()
  self.dialogContainer.id = "dialog-container"
  self.dialogContainer.addClass("dialog-container")
  discard procCall self.Component.addComponent(self.dialogContainer)

  self.dialogTitle = newHBox()
  self.dialogTitle.id = "dialog-title"
  self.dialogTitle.addClass("dialog-title")
  self.dragInitiator = self.dialogTitle
  discard self.dialogContainer.addComponent(self.dialogTitle)

  self.dialogTitleLabel = newLabel("HaxeUI")
  self.dialogTitleLabel.id = "dialog-title-label"
  self.dialogTitleLabel.addClass("dialog-title-label")
  discard self.dialogTitle.addComponent(self.dialogTitleLabel)

  self.dialogCloseButton = newImage()
  self.dialogCloseButton.id = "dialog-close-button"
  self.dialogCloseButton.addClass("dialog-close-button")
  discard self.dialogTitle.addComponent(self.dialogCloseButton)

  self.dialogContent = newVBox()
  self.dialogContent.id = "dialog-content"
  self.dialogContent.addClass("dialog-content")
  discard self.dialogContainer.addComponent(self.dialogContent)

  self.dialogFooterContainer = newBox()
  self.dialogFooterContainer.id = "dialog-footer-container"
  self.dialogFooterContainer.addClass("dialog-footer-container")
  discard self.dialogContainer.addComponent(self.dialogFooterContainer)

  self.dialogFooter = newHBox()
  self.dialogFooter.id = "dialog-footer"
  self.dialogFooter.addClass("dialog-footer")
  discard self.dialogFooterContainer.addComponent(self.dialogFooter)
  self.dialogFooterContainer.hide()

  let selfRef = self
  self.dialogContent.registerEvent(EventResize, proc(e: UIEvent) = selfRef.autoSizeToContent())
  self.dialogFooter.registerEvent(EventResize, proc(e: UIEvent) = selfRef.autoSizeToContent())
  self.dialogCloseButton.registerEvent(EventClick, proc(e: MouseEvent) = selfRef.hideDialog(DialogButtonCancel))
  self.registerEvent(EventSubmit, proc(e: UIEvent) =
    if selfRef.defaultButton.len > 0: selfRef.hideDialog(DialogButton(selfRef.defaultButton)))

proc newDialogBase*(): DialogBase =
  result = DialogBase()
  result.initDialogBase()
  result.addTypeClasses("DialogBase", "Box")

method addComponent*(self: DialogBase, child: Component): Component =
  if child == self.dialogContainer:
    return procCall self.Component.addComponent(child)
  self.dialogContent.addComponent(child)

proc makeButtonHandler(dlg: DialogBase, btn: DialogButton): proc(e: MouseEvent) {.closure.} =
  ## separate scope per button (a loop-local closure would capture only the last one)
  result = proc(e: MouseEvent) = dlg.hideDialog(btn)

proc createButtons*(self: DialogBase) =
  if self.buttonsCreated: return
  let btnSeq = self.buttons.toSeq()
  if btnSeq.len == 0: return
  for btn in btnSeq:
    let b = newButton(string(btn))
    b.id = ($btn).toLowerAscii()
    if self.defaultButton.len > 0 and string(btn) == self.defaultButton: b.addClass("emphasized")
    b.registerEvent(EventClick, makeButtonHandler(self, btn))
    self.addFooterComponent(b)
  self.buttonsCreated = true

method validateComponentLayout*(self: DialogBase): bool =
  result = procCall self.Box.validateComponentLayout()
  self.dialogTitle.width = self.layout.innerWidth()
  if not self.autoSizeDialog:
    let offset = self.layout.paddingLeft() + self.layout.paddingRight()
    if self.dialogContent.width() != self.width() - offset: self.dialogContent.width = self.width() - offset
    if self.dialogFooterContainer.width() != self.width() - offset:
      self.dialogFooterContainer.width = self.width() - offset

proc centerDialogComponent*(self: DialogBase, validate: bool = true) =
  if self.isDisposed: return
  if validate: self.syncComponentValidation()
  var cw, ch: float
  let dp = self.dialogParent
  if not dp.isNil:
    if validate: dp.syncComponentValidation()
    cw = dp.componentWidth(); ch = dp.componentHeight()
  else:
    cw = screen.instance().width; ch = screen.instance().height
  var x = (cw / 2) - (self.componentWidth() / 2)
  var y = (ch / 2) - (self.componentHeight() / 2)
  if self.forcedLeft.isSome and self.forcedLeft.get() > 0: x = self.forcedLeft.get()
  if self.forcedTop.isSome and self.forcedTop.get() > 0: y = self.forcedTop.get()
  self.moveComponent(x, y)

proc showDialog*(self: DialogBase, modal: bool = true) =
  self.modal = modal
  # a position assigned before showing disables auto centring (Haxe: set_left/set_top)
  if self.left != 0 or self.top != 0:
    self.autoCenterDialog = false
    self.forcedLeft = some(self.left)
    self.forcedTop = some(self.top)
  let dp = self.dialogParent
  self.autoSizeDialog = self.autoWidth()
  if self.modal:
    if self.overlay.isNil:
      self.overlay = newComponent()
      self.overlay.id = "modal-background"
      self.overlay.addClass("modal-background")
      self.overlay.percentWidth = some(100.0)
      self.overlay.percentHeight = some(100.0)
      let selfRef = self
      self.overlay.registerEvent(EventClick, proc(e: MouseEvent) =
        if selfRef.closable: selfRef.hideDialog(DialogButtonCancel))
    if not dp.isNil:
      self.includeInLayout = false
      self.overlay.includeInLayout = false
      self.overlay.height = dp.height()
      self.overlay.width = dp.width()
      discard dp.addComponent(self.overlay)
    else:
      discard screen.instance().addComponent(self.overlay)
  self.createButtons()
  self.hidden = false
  if not dp.isNil: discard dp.addComponent(self) else: discard screen.instance().addComponent(self)
  self.syncComponentValidation()
  if not self.autoHeight():
    self.dialogContainer.percentHeight = some(100.0)
    self.dialogContent.percentHeight = some(100.0)
  if self.centerDialog: self.centerDialogComponent()
  let selfRef = self
  callLater(proc() =
    if selfRef.isDisposed: return
    if selfRef.centerDialog: selfRef.centerDialogComponent()
    callLater(proc() =
      if selfRef.isDisposed: return
      if selfRef.centerDialog: selfRef.centerDialogComponent()
      selfRef.forcedLeft = none(float)
      selfRef.forcedTop = none(float)
      selfRef.shown = true
      if not dp.isNil:
        selfRef.parentResizeCb = proc(e: UIEvent) =
          if not selfRef.overlay.isNil:
            selfRef.overlay.width = dp.width()
            selfRef.overlay.height = dp.height()
          if selfRef.autoCenterDialog:
            selfRef.forcedLeft = none(float); selfRef.forcedTop = none(float)
            selfRef.centerDialogComponent(false)
        dp.registerEvent(EventResize, selfRef.parentResizeCb)
      else:
        selfRef.screenResizeCb = proc(e: UIEvent) =
          if selfRef.autoCenterDialog:
            selfRef.forcedLeft = none(float); selfRef.forcedTop = none(float)
            selfRef.centerDialogComponent()
        screen.instance().registerEvent(EventResize, selfRef.screenResizeCb)))

proc hideDialog*(self: DialogBase, button: DialogButton) =
  self.selectedButton = button
  let selfRef = self
  proc finish(valid: bool) =
    if not valid or selfRef.isDisposed: return
    let ev = newDialogEvent("dialogClosed", selfRef.selectedButton)
    selfRef.dispatch(ev)
    if ev.canceled: return
    selfRef.hidden = true
    let dp = selfRef.dialogParent
    if not selfRef.screenResizeCb.isNil: screen.instance().unregisterEvent(EventResize, selfRef.screenResizeCb)
    if not selfRef.parentResizeCb.isNil and not dp.isNil: dp.unregisterEvent(EventResize, selfRef.parentResizeCb)
    if selfRef.modal and not selfRef.overlay.isNil:
      if not dp.isNil: discard dp.removeComponent(selfRef.overlay, dispose = selfRef.destroyOnClose)
      else: discard screen.instance().removeComponent(selfRef.overlay, dispose = selfRef.destroyOnClose)
      if selfRef.destroyOnClose: selfRef.overlay = nil
    if not dp.isNil: discard dp.removeComponent(selfRef, dispose = selfRef.destroyOnClose)
    else: discard screen.instance().removeComponent(selfRef, dispose = selfRef.destroyOnClose)
  if self.validateDialogHook.isNil: finish(true)
  else: self.validateDialogHook(button, finish)
