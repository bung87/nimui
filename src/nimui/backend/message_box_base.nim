## Base message box dialogue pairing an informative icon with formatted description text.

import ../containers/dialogs/dialog
import ../containers/hbox
import ../components/label
import ../components/image
import std/options
import ../util/variant
export dialog

type
  MessageBoxType* {.pure.} = enum
    Info = "info"
    Question = "question"
    Warning = "warning"
    Error = "error"
    YesNo = "yesno"

  MessageBoxBase* = ref object of Dialog
    msgIcon*: Image
    msgLabel*: Label
    boxTypeVal*: MessageBoxType

proc initMessageBoxBase*(self: MessageBoxBase, message: string, titleText: string, msgType: MessageBoxType) =
  self.initDialogBase()
  let selfRef = self
  # initDialogBase bypasses newDialog(), so wire the dialogClosed -> onClosedCallback
  # bridge here; otherwise messageBox() callbacks would never run.
  self.registerEvent(EventDialogClosed, proc(e: DialogEvent) =
    if not selfRef.onClosedCallback.isNil:
      selfRef.onClosedCallback(e.button))
  self.title = titleText
  self.boxTypeVal = msgType

  let row = newHBox()
  row.percentWidth = 100.0
  row.customStyle.horizontalSpacing = some(10.0)

  self.msgIcon = newImage()
  self.msgIcon.id = "iconImage"
  self.msgIcon.addClass("messagebox-icon")
  discard row.addComponent(self.msgIcon)

  self.msgLabel = newLabel(message)
  self.msgLabel.id = "messageLabel"
  self.msgLabel.percentWidth = 100.0
  discard row.addComponent(self.msgLabel)

  discard self.addComponent(row)
  if msgType != MessageBoxType.Info or true:
    self.msgIcon.addClass($msgType)
    self.addClass($msgType)

proc newMessageBoxBase*(message: string, titleText: string = "Message", msgType: MessageBoxType = MessageBoxType.Info): MessageBoxBase =
  result = MessageBoxBase()
  result.initMessageBoxBase(message, titleText, msgType)
  result.addTypeClasses("MessageBoxBase", "Dialog", "DialogBase", "Box")
