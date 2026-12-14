## Hooks between the SDL event loop and the text-input implementation (avoids import cycles).
var
  textInputStartHook*: proc() {.closure.} = nil
  textInputStopHook*: proc() {.closure.} = nil
  handleTextInputProc*: proc(text: string) {.closure.} = nil
  clipboardGetHook*: proc(): string {.closure.} = nil
  clipboardSetHook*: proc(text: string) {.closure.} = nil

proc handleTextInput*(text: string) =
  if not handleTextInputProc.isNil: handleTextInputProc(text)

proc startTextInput*() =
  if not textInputStartHook.isNil: textInputStartHook()
proc stopTextInput*() =
  if not textInputStopHook.isNil: textInputStopHook()

var internalClipboard: string   # fallback when no platform clipboard is wired
proc getClipboard*(): string =
  if not clipboardGetHook.isNil: clipboardGetHook() else: internalClipboard
proc setClipboard*(text: string) =
  internalClipboard = text
  if not clipboardSetHook.isNil: clipboardSetHook(text)
