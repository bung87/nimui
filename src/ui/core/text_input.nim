## Editable text (TextField / TextArea). Editing logic lives in backend/text_input_impl + text_field.
import ../core/component_base
import ../backend/text_base
import ../backend/text_input_impl
export text_base, text_input_impl

proc newTextInput*(): TextInput =
  result = TextInput(depth: -1, isAllInvalid: true, implFontSize: 14.0, implColor: -1, implBackgroundColor: -1)
  result.initTextInputImpl()
