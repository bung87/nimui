## DOM backend "text field" core: editing is done by native <input>/<textarea> elements, so the
## pixie editor's input routing hooks are no-ops here; only the type and focus bookkeeping remain.
import std/dom

type
  TextField* = ref object of RootObj
    el*: Element            ## the native <input> / <textarea>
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
