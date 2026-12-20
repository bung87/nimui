## Static text display label with word wrapping, clipping, and HTML formatting.

import std/options
import ../core/component
export component
import ../core/interactive_component
import ../core/text_display
import ../geom/size as geomSize
import ../layouts/default_layout
import ../behaviours/data_behaviour
import ../behaviours/behaviour
import ../events/ui_event
import ../locale/locale_manager
export interactive_component
export default_layout
export data_behaviour

type
  Label* = ref object of Component
    textAlign*: string

  LabelLayout* = ref object of DefaultLayout

# --- forward declarations (auto) ---
method resizeChildren*(self: LabelLayout)
method repositionChildren*(self: LabelLayout)
method calcAutoSize*(self: LabelLayout, exclusions: seq[Component] = @[]): Size
proc newLabelLayout*(): LabelLayout =
  LabelLayout()

method resizeChildren*(self: LabelLayout) =
  if self.component.isNil: return
  let disp = self.component.getTextDisplay()
  if disp.isNil: return

  if not self.component.autoWidth:
    disp.width = max(0.0, self.component.width() - self.paddingLeft() - self.paddingRight())
  else:
    disp.width = disp.textWidth()

  if self.component.autoHeight:
    disp.height = disp.textHeight()
  else:
    disp.height = self.component.height()

method repositionChildren*(self: LabelLayout) =
  if self.component.isNil: return
  let disp = self.component.getTextDisplay()
  if not disp.isNil:
    disp.left = self.paddingLeft()
    disp.top = self.paddingTop()

method calcAutoSize*(self: LabelLayout, exclusions: seq[Component] = @[]): Size =
  let size = procCall self.DefaultLayout.calcAutoSize(exclusions)
  if not self.component.isNil:
    let disp = self.component.getTextDisplay()
    if not disp.isNil:
      size.width += disp.textWidth()
      size.height += disp.textHeight()
  size

type
  LabelTextBehaviour* = ref object of DataBehaviour

method validateData*(self: LabelTextBehaviour) =
  let disp = self.component.getTextDisplay()
  # an auto-width label must re-measure the new text unwrapped: drop the width/measure cached from the old text
  if self.component.autoWidth and disp.text != localizeText(self.value.toString()):
    disp.width = 0
    disp.textWidthVal = 0
  disp.text = localizeText(self.value.toString())
  self.component.dispatch(newUIEvent(EventChange))

proc registerLabelBehaviours*(self: Label) =
  self.behaviours.register("text", proc(c: ComponentRoot): Behaviour =
    let b = LabelTextBehaviour()
    b.initBehaviour(c)
    b
  )

proc newLabel*(text: string = ""): Label =
  result = Label(textAlign: "left")
  result.layoutFactory = proc(): Layout = newLabelLayout()
  result.initComponent("Label")
  result.addTypeClasses("Label")
  discard result.createTextDisplay()
  result.registerLabelBehaviours()

  if text.len > 0:
    result.text = text
