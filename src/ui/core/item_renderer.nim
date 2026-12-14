## Repeater item renderer binding arbitrary data models to visual sub-components.

import std/tables
import std/options
import ../util/variant
import ../core/component
export component
import ../core/interactive_component
import ../containers/box
import ../components/label
import ../components/image
import ../events/ui_event
import ../events/mouse_event
import ../events/item_event
import ../events/item_renderer_event

proc newItemRenderer*(): ItemRenderer =
  result = ItemRenderer(
    autoRegisterInteractiveEvents: true,
    recursiveStyling: false,
    allowLayoutProperties: true,
    maxRecursionLevel: 5,
    allowHover: true,
    itemData: newVariant(),
    itemIndex: -1
  )
  result.initComponent("ItemRenderer", "Box")
  result.addTypeClasses("ItemRenderer", "Box")

  let selfRef = result
  selfRef.registerEvent(EventMouseOver, proc(e: MouseEvent) =
    if not selfRef.allowHover: return
    selfRef.addClass(":hover", true, selfRef.recursiveStyling)
  )
  selfRef.registerEvent(EventMouseOut, proc(e: MouseEvent) =
    if not selfRef.allowHover: return
    selfRef.removeClass(":hover", true, selfRef.recursiveStyling)
  )
  selfRef.registerEvent(EventMouseDown, proc(e: MouseEvent) =
    selfRef.addClass(":down", true, selfRef.recursiveStyling)
  )
  selfRef.registerEvent(EventMouseUp, proc(e: MouseEvent) =
    selfRef.removeClass(":down", true, selfRef.recursiveStyling)
  )

itemRendererFactory = newItemRenderer

proc data*(self: ItemRenderer): Variant {.inline.} =
  self.itemData

proc `data=`*(self: ItemRenderer, value: Variant) =
  self.itemData = value
  self.invalidateComponentData()

proc applyItemValue(target: Component, v: Variant) =
  if target.isNil: return
  if v.isObject:
    for k, sub in v.objVal:
      if target.behaviours.isRegistered(k): target.behaviours.set(k, sub)
    return
  if target of Image: target.behaviours.set("resource", v)
  elif target.nodeName == "button": target.behaviours.set("text", toVariant(v.toString()))   # Haxe: Button @:value(text)
  elif target.behaviours.isRegistered("value") and not (target of Label): target.behaviours.set("value", v)
  elif target.behaviours.isRegistered("text"): target.behaviours.set("text", toVariant(v.toString()))

method validateComponentData*(self: ItemRenderer) =
  procCall self.Component.validateComponentData()
  let d = self.itemData
  if not d.isNull:
    if d.isObject:
      var usedText = false
      var usedIcon = false
      for key, val in d.objVal:
        let child = findComponent[Component](self, key)
        if not child.isNil and child != Component(self):
          applyItemValue(child, val)
          if key == "text": usedText = true
          if key in ["icon", "image", "resource"]: usedIcon = true
      if not usedText and d.hasField("text"):
        let lbl = findComponent[Label](self, "")
        if not lbl.isNil: lbl.text = d.getField("text").toString()
      if not usedIcon:
        for k in ["icon", "image", "resource"]:
          if d.hasField(k):
            let img = findComponent[Image](self, "")
            if not img.isNil: img.behaviours.set("resource", d.getField(k))
            break
    else:
      let lbl = findComponent[Label](self, "")
      if not lbl.isNil: lbl.text = d.toString()

  var ev = newItemRendererEvent(EventRendererDataChanged, self)
  self.dispatch(ev)
