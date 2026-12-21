## DOM backend "text field" core: editing is done by native <input>/<textarea> elements, so the
## pixie editor's input routing hooks are no-ops here; only the type and focus bookkeeping remain.
import std/dom

type
  TextField* = ref object of RootObj
    el*: Element            ## the native <input> / <textarea>
    hl*: Element            ## coloured text layer behind a transparent-text textarea (styled spans), nil without spans
    hlRev*: int             ## styleSpansRev the layer's html was built from
    hlBoxStale*, hlHtmlStale*: bool
    lastText*: string       ## the text last pushed into the element (skips the O(n) value comparison when unchanged)
    multiline*: bool
    password*: bool
    textChangedCbs*: seq[proc(text: string) {.closure.}]
    caretMovedCbs*: seq[proc() {.closure.}]

var currentFocus*: TextField = nil

proc textFieldMouseMove*(x, y: float) = discard
proc textFieldMouseDown*(x, y: float) = discard
proc textFieldMouseUp*() = discard
proc textFieldKeyDown*(code: int, shift, ctrl: bool) = discard
proc textFieldKeyUp*(code: int) = discard
proc textFieldTextInput*(text: string) = discard

# ---- edit commands (parity with the native text field): the browser's input element provides undo/redo itself
proc selectAll*(self: TextField) =
  if not self.el.isNil: {.emit: "`self`.el.select();".}
proc undo*(self: TextField) =
  if not self.el.isNil: {.emit: "`self`.el.focus(); document.execCommand('undo');".}
proc redo*(self: TextField) =
  if not self.el.isNil: {.emit: "`self`.el.focus(); document.execCommand('redo');".}
proc canUndo*(self: TextField): bool = true      # the browser keeps the history; it cannot be queried
proc canRedo*(self: TextField): bool = true
proc clearHistory*(self: TextField) = discard
