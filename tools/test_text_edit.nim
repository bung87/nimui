## selectAll / undo / redo on a text field component
import std/strutils
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/runtime_component_builder
import ../src/nimui/components/[text_field, text_edit_commands]
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/screen_impl
import ../src/nimui/backend/component_impl
import ../src/nimui/util/variant
import ../src/nimui/backend/text_field
applyCurrentTheme()
var failures = 0
proc check(ok: bool, msg: string) =
  echo (if ok: "PASS  " else: "FAIL  "), msg
  if not ok: inc failures
let root = fromString("<vbox><textfield id=\"t\" width=\"200\" text=\"hello\"/></vbox>")
discard screen.instance().addComponent(root); settle()
let t = findComponent[Component](root, "t")
proc txt(): string = t.textInput.tf.text()
t.textInput.tf.clearHistory()      # the initial text is not an undo step (apps call clearHistory() after loading content)
proc append(s: string) =
  t.textInput.tf.caretPosition = txt().len
  t.textInput.tf.insertText(s); settle()
append(" world")
check(txt().endsWith("world") and canUndo(t), "edit makes undo available: " & txt())
append("!")
undo(t); check(not txt().endsWith("!"), "undo removes the last edit: " & txt())
check(canRedo(t), "redo available after undo")
redo(t); check(txt().endsWith("!"), "redo restores it: " & txt())
undo(t); undo(t)
check(txt() == "hello", "two undos return to the original: " & txt())
check(not canUndo(t), "nothing left to undo")
append("X")
check(not canRedo(t), "a new edit clears the redo history")
selectAll(t)
check(t.textInput.tf.selectionStart == 0 and t.textInput.tf.selectionEnd == txt().len, "selectAll selects everything")
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
