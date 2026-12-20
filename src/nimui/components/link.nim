## Hyperlink label with visual underline and pointer cursor styling.

import ./label
export label

type
  Link* = ref object of Label

proc newLink*(text: string = ""): Link =
  result = Link()
  result.layoutFactory = proc(): Layout = newLabelLayout()
  result.initComponent("Link", "Label")
  result.addTypeClasses("Link", "Label")
  discard result.createTextDisplay()
  result.registerLabelBehaviours()
  result.addClass("link")
  if text.len > 0:
    result.text = text
