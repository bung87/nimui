## Standard repeater item renderer: optional icon + label (port of haxe.ui.core.BasicItemRenderer).

import std/options
import ../core/item_renderer
import ../components/image
import ../components/label
import ../containers/box
import ../containers/hbox
import ../util/variant
import ../util/color
export box

type
  BasicItemRenderer* = ref object of ItemRenderer
    iconDisplay*: Image
    labelDisplay*: Label

proc newBasicItemRenderer*(): BasicItemRenderer =
  result = BasicItemRenderer()
  result.initComponent("BasicItemRenderer", "ItemRenderer", "Box")
  result.addTypeClasses("BasicItemRenderer", "ItemRenderer", "Box")

  let hbox = newHBox()
  hbox.addClass("basic-renderer-container")
  result.iconDisplay = newImage()
  result.iconDisplay.id = "icon"
  result.iconDisplay.addClass("basic-renderer-icon")
  result.iconDisplay.verticalAlign = "center"
  discard hbox.addComponent(result.iconDisplay)
  result.labelDisplay = newLabel()
  result.labelDisplay.id = "text"
  result.labelDisplay.addClass("basic-renderer-label")
  result.labelDisplay.verticalAlign = "center"
  discard hbox.addComponent(result.labelDisplay)
  discard result.addComponent(hbox)

method validateComponentData*(self: BasicItemRenderer) =
  procCall self.ItemRenderer.validateComponentData()
  let d = self.itemData
  var hasText = false
  var hasIcon = false
  if d.isObject:
    hasText = d.hasField("text") and d.getField("text").toString().len > 0
    for k in ["icon", "image", "resource"]:
      if d.hasField(k) and not d.getField(k).isNull: hasIcon = true
  elif not d.isNull:
    hasText = d.toString().len > 0
  if hasText: self.labelDisplay.show() else: self.labelDisplay.hide()
  if hasIcon: self.iconDisplay.show() else: self.iconDisplay.hide()
  if d.isObject:
    if d.hasField("color"):
      self.labelDisplay.customStyle.color = some(int(color.fromString(d.getField("color").toString())))
    if d.hasField("bold"): self.labelDisplay.customStyle.fontBold = some(d.getField("bold").toString() == "true")
    if d.hasField("italic"): self.labelDisplay.customStyle.fontItalic = some(d.getField("italic").toString() == "true")
    if d.hasField("underline"): self.labelDisplay.customStyle.fontUnderline = some(d.getField("underline").toString() == "true")
