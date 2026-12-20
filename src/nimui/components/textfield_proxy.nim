## Tiny helper so ported @:bind code can treat a component found by id as a text field.
import ../core/component
import ../components/text_field
import ../events/ui_event

type TextFieldProxy* = TextField

proc asTextField*(c: Component): TextFieldProxy = TextField(c)

proc onChange*(self: TextField, cb: proc() {.closure.}) =
  self.registerEvent(EventChange, proc(e: UIEvent) = cb())
