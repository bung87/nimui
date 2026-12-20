## Complete Dialog component supporting global action dismissal and custom callback bindings.

import ./dialog_button
import ../../backend/dialog_base
import ../../events/ui_event
export dialog_base

type
  Dialog* = ref object of DialogBase
    onClosedCallback*: proc(btn: DialogButton) {.closure.}

# --- forward declarations (auto) ---
proc onDialogClosed*(self: Dialog, callback: proc(btn: DialogButton) {.closure.})
proc newDialog*(): Dialog =
  result = Dialog(onClosedCallback: nil)
  result.initDialogBase()
  result.addTypeClasses("Dialog", "DialogBase", "Box")

  let selfRef = result
  selfRef.registerEvent(EventDialogClosed, proc(e: DialogEvent) =
    if not selfRef.onClosedCallback.isNil:
      selfRef.onClosedCallback(e.button)
  )

proc onDialogClosed*(self: Dialog, callback: proc(btn: DialogButton) {.closure.}) =
  self.onClosedCallback = callback
