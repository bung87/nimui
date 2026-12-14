## Link with a leading icon (port of haxe.ui.components.IconLink: hbox{image, link}).

import ../containers/hbox
import ../layouts/horizontal_layout
import ../layouts/layout as layoutMod
import ../components/image
import ../components/link
import ../util/variant
import ../behaviours/behaviour
import ../behaviours/data_behaviour
export hbox

type
  IconLink* = ref object of HBox
  IconLinkTextBehaviour* = ref object of DataBehaviour
  IconLinkIconBehaviour* = ref object of DataBehaviour

proc ilLink(c: Component): Link = findComponent[Link](c, "link", false)
proc ilIcon(c: Component): Image = findComponent[Image](c, "linkIcon", false)

method validateData*(self: IconLinkTextBehaviour) =
  let l = ilLink(self.component)
  l.text = self.value.toString()
  l.show()

method validateData*(self: IconLinkIconBehaviour) =
  let i = ilIcon(self.component)
  i.resource = self.value
  i.show()

proc newIconLink*(text: string = "", icon: Variant = newVariant()): IconLink =
  result = IconLink()
  result.layoutFactory = proc(): Layout = newHorizontalLayout()
  result.initComponent("IconLink", "HBox", "Box")
  result.addTypeClasses("IconLink", "HBox", "Box")
  Box(result).registerBoxBehaviours()
  let img = newImage()
  img.id = "linkIcon"
  img.verticalAlign = "center"
  img.hide()
  discard result.addComponent(img)
  let lnk = newLink()
  lnk.id = "link"
  lnk.verticalAlign = "center"
  lnk.hide()
  discard result.addComponent(lnk)
  result.behaviours.register("text", proc(c: ComponentRoot): Behaviour =
    let b = IconLinkTextBehaviour(); b.initBehaviour(c); b)
  result.behaviours.register("icon", proc(c: ComponentRoot): Behaviour =
    let b = IconLinkIconBehaviour(); b.initBehaviour(c); b)
  if text.len > 0: result.behaviours.set("text", toVariant(text))
  if not icon.isNull: result.behaviours.set("icon", icon)
