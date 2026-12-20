## Compound container with integrated icon decorator image.

import ../containers/box
import ../components/image
import ../util/variant
export box

type
  Decorator* = ref object of Box

# --- forward declarations (auto) ---
proc `icon=`*(self: Decorator, val: Variant)
proc newDecorator*(): Decorator =
  result = Decorator()
  result.initComponent("Decorator", "Box")
  result.addTypeClasses("Decorator", "Box")
  Box(result).registerBoxBehaviours()

proc `icon=`*(self: Decorator, val: Variant) =
  var img = findComponent[Image](self, "")
  if img.isNil:
    img = newImage()
    discard self.addComponent(img)
  img.resource = val
