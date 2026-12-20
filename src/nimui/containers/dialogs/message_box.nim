## Standard alert, confirmation, and error dialog preset with appropriate buttons and icons.

import ./dialog_button
import ../../locale/locale_manager
import ./dialog
import ../../backend/message_box_base
export message_box_base

type
  MessageBox* = ref object of MessageBoxBase

proc newMessageBox*(message: string, title: string = "Message", msgType: MessageBoxType = MessageBoxType.Info): MessageBox =
  result = MessageBox()
  result.initMessageBoxBase(message, title, msgType)
  result.addTypeClasses("MessageBox", "MessageBoxBase", "Dialog", "DialogBase", "Box")

  if title == "Message":
    # Haxe: title defaults to "Message", then onInitialize swaps in the per-type localised title
    result.title = case msgType
      of MessageBoxType.Info: "{{messagebox.title.info}}"
      of MessageBoxType.Question, MessageBoxType.YesNo: "{{messagebox.title.question}}"
      of MessageBoxType.Warning: "{{messagebox.title.warning}}"
      of MessageBoxType.Error: "{{messagebox.title.error}}"

  case msgType
  of MessageBoxType.Info:
    result.buttons = DialogButtonOk
  of MessageBoxType.Question:
    result.buttons = DialogButtonYes | DialogButtonNo | DialogButtonCancel
  of MessageBoxType.Warning, MessageBoxType.Error:
    result.buttons = DialogButtonClose
  of MessageBoxType.YesNo:
    result.buttons = DialogButtonYes | DialogButtonNo
