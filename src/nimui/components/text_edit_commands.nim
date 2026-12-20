## Edit commands for text inputs (textfield, textarea, ...): select all, undo, redo.
## `Edit` menus can call these and use canUndo/canRedo to enable or disable their items.
## Native: a bounded history (200 steps, every text change is one step; Ctrl/Cmd+Z, Ctrl+Y and Ctrl+Shift+Z work while
## focused). Browser: delegated to the <input>/<textarea> element (history cannot be queried: canUndo/canRedo are true).
import ../core/component
import ../core/component_base
import ../backend/text_field

template withField(c: Component, body: untyped) =
  if not c.isNil and not c.textInput.isNil and not c.textInput.tf.isNil:
    let f {.inject.} = c.textInput.tf
    body

proc selectAll*(c: Component) = withField(c): f.selectAll()
proc undo*(c: Component) = withField(c): f.undo()
proc redo*(c: Component) = withField(c): f.redo()
proc canUndo*(c: Component): bool =
  withField(c): result = f.canUndo()
proc canRedo*(c: Component): bool =
  withField(c): result = f.canRedo()
