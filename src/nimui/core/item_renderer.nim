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
  elif target.nodeName in ["button", "textfield", "textarea"]: target.behaviours.set("text", toVariant(v.toString()))   # Haxe: @:value(text)
  elif target.behaviours.isRegistered("value") and not (target of Label): target.behaviours.set("value", v)
  elif target.behaviours.isRegistered("text"): target.behaviours.set("text", toVariant(v.toString()))

proc onItemChange(self: ItemRenderer, e: UIEvent) =
  ## Haxe ItemRenderer.onItemChange: a child component edited by the user writes its value back into the row's data
  ## (field named like the child's id; an object-valued field keeps its shape and gets `value`) and tells the list
  ## through ItemEvents - this is what makes input components inside a table / list cell editable.
  if self.updatingValues or self.itemIndex < 0: return
  let target = e.target
  if target.isNil or target == Component(self): return
  let v = if target.nodeName in ["textfield", "textarea"]: toVariant(target.behaviours.get("text").toString()) else: target.value()
  var d = self.itemData
  if not d.isNull and d.isObject and target.id.len > 0 and d.hasField(target.id):
    var cur = d.getField(target.id)
    if cur.isObject and not v.isObject:
      if cur.hasField("value") and cur.getField("value").toString() == v.toString(): return
      cur.setField("value", v)
    else:
      if cur.toString() == v.toString(): return      # not an edit (the value was just pushed in)
      d.setField(target.id, v)
  var ev = newItemEvent(EventItemComponentEvent)
  ev.source = target; ev.sourceEvent = e; ev.itemIndex = self.itemIndex; ev.itemData = self.itemData
  self.dispatch(ev)
  var ev2 = newItemEvent(EventItemComponentChangeEvent)
  ev2.source = target; ev2.sourceEvent = e; ev2.itemIndex = self.itemIndex; ev2.itemData = self.itemData
  self.dispatch(ev2)

proc registerChangeEvents(self: ItemRenderer) =
  if self.changeHandler.isNil:
    let selfRef = self
    self.changeHandler = proc(e: UIEvent) = selfRef.onItemChange(e)
  let h = self.changeHandler
  self.walkComponents(proc(c: Component): bool =
    if c != Component(self) and c of InteractiveComponent and not c.hasEvent(EventChange, h):
      c.registerEvent(EventChange, h)
    true)

method validateComponentData*(self: ItemRenderer) =
  procCall self.Component.validateComponentData()
  self.updatingValues = true
  defer: self.updatingValues = false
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

  self.updatingValues = false
  if self.autoRegisterInteractiveEvents: self.registerChangeEvents()
  var ev = newItemRendererEvent(EventRendererDataChanged, self)
  self.dispatch(ev)
