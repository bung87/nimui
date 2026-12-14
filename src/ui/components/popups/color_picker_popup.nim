## DropDown (type="color") that shows the selected colour as a swatch and opens a ColorPicker popup
## (port of haxe.ui.components.popups.ColorPickerPopup incl. liveTracking and Cancel/Apply buttons).

import std/[tables, options]
import ../../components/label
import ../../layouts/vertical_layout
import ../../core/component
export component
import ../../core/xml_hook
import ../../containers/box
import ../../containers/vbox
import ../../components/button
import ../../components/drop_down
import ../../components/color_picker
import ../../util/color
import ../../util/variant
import ../../events/ui_event
import ../../events/mouse_event

type
  ColorPickerPopup* = ref object of DropDown
    liveTrackingVal*: bool

  ColorPickerPopupView* = ref object of VBox
    dropdown*: DropDown
    liveTrackingVal: bool
    picker*: ColorPicker
    cancelApplyButtons*: Component

  ColorPickerPopupHandler* = ref object of IDropDownHandler
    dropdown*: ColorPickerPopup
    view*: ColorPickerPopupView
    cachedColor*: Option[Color]

const ViewXml = """<vbox style="spacing:0;padding:5px;">
    <color-picker id="picker" />
    <box id="cancelApplyButtons" style="padding-top: 5px;" width="100%" hidden="true">
        <hbox horizontalAlign="right">
            <button id="cancelButton" text="Cancel" styleName="text-small" style="padding: 4px 8px;" />
            <button id="applyButton" text="Apply" styleName="text-small" style="padding: 4px 8px;" />
        </hbox>
    </box>
</vbox>"""

# ------------------------------------------------------------------ view
proc liveTracking*(self: ColorPickerPopupView): bool = self.liveTrackingVal
proc `liveTracking=`*(self: ColorPickerPopupView, value: bool) =
  self.liveTrackingVal = value
  if not self.cancelApplyButtons.isNil:
    if value: self.cancelApplyButtons.hide() else: self.cancelApplyButtons.show()

proc currentColor*(self: ColorPickerPopupView): Color = self.picker.currentColor
proc `currentColor=`*(self: ColorPickerPopupView, value: Color) = self.picker.currentColor = value

proc newColorPickerPopupView*(dd: DropDown): ColorPickerPopupView =
  result = ColorPickerPopupView(liveTrackingVal: true)
  result.initComponent("ColorPickerPopupView", "VBox", "Box")
  result.addTypeClasses("ColorPickerPopupView", "VBox", "Box")
  Box(result).registerBoxBehaviours()
  result.dropdown = dd
  let tree = buildXml(ViewXml)
  # the XML root *is* the view's content: move its children in (Haxe @:xml root merge)
  result.layout = newVerticalLayout()
  result.applyInlineStyle("spacing:0;padding:5px;")
  for c in tree.childComponents: discard result.addComponent(c)
  result.picker = findComponent[ColorPicker](result, "picker")
  result.cancelApplyButtons = findComponent[Component](result, "cancelApplyButtons")
  let selfRef = result
  result.picker.registerEvent(EventChange, proc(e: UIEvent) =
    if selfRef.liveTrackingVal: selfRef.dispatch(newUIEvent(EventChange)))
  findComponent[Component](result, "cancelButton").registerEvent(EventClick, proc(e: MouseEvent) =
    selfRef.dropdown.hideDropDown())
  findComponent[Component](result, "applyButton").registerEvent(EventClick, proc(e: MouseEvent) =
    selfRef.dispatch(newUIEvent(EventChange))
    selfRef.dropdown.hideDropDown())

# ------------------------------------------------------------------ handler
proc previewOf(self: ColorPickerPopupHandler): Component =
  findComponent[Component](self.dropdown, "selectedColorPreview")

proc onColorChange(self: ColorPickerPopupHandler) =
  if not self.view.isNil: self.cachedColor = some(self.view.currentColor)
  let preview = self.previewOf()
  if not preview.isNil and self.cachedColor.isSome:
    preview.customStyle.backgroundColor = some(self.cachedColor.get().toInt())
    preview.invalidateComponentStyle()
    let ev = newUIEvent(EventChange)
    ev.value = toVariant(self.cachedColor.get().toHex())
    self.dropdown.dispatch(ev)

method component*(self: ColorPickerPopupHandler): Component =
  if self.view.isNil:
    let v = newColorPickerPopupView(self.dropdown)
    v.liveTracking = self.dropdown.liveTrackingVal
    if self.cachedColor.isSome: v.currentColor = self.cachedColor.get()
    let selfRef = self
    v.registerEvent(EventChange, proc(e: UIEvent) = selfRef.onColorChange())
    self.view = v
  self.view

method prepare*(self: ColorPickerPopupHandler, wrapper: Box) =
  discard self.component()
  if self.cachedColor.isSome: self.view.currentColor = self.cachedColor.get()

method selectedItem*(self: ColorPickerPopupHandler): Variant =
  if not self.view.isNil: self.cachedColor = some(self.view.currentColor)
  if self.cachedColor.isSome: toVariant(self.cachedColor.get().toHex()) else: newVariant()

method `selectedItem=`*(self: ColorPickerPopupHandler, value: Variant) =
  if value.isNull: return
  let col = if value.kind == vkString: color.fromString(value.toString()) else: Color(value.toInt())
  let changed = self.cachedColor.isNone or self.cachedColor.get() != col
  self.cachedColor = some(col)
  if not self.view.isNil: self.view.currentColor = col
  if changed: self.onColorChange()

# ------------------------------------------------------------------ component
proc liveTracking*(self: ColorPickerPopup): bool = self.liveTrackingVal
proc `liveTracking=`*(self: ColorPickerPopup, value: bool) = self.liveTrackingVal = value

proc currentColor*(self: ColorPickerPopup): Color =
  let v = self.selectedItem
  if v.isNull: Color(0) else: color.fromString(v.toString())
proc `currentColor=`*(self: ColorPickerPopup, col: Color) = self.selectedItem = toVariant(col.toHex())

proc newColorPickerPopup*(initialColor: Color = Color(0x000000)): ColorPickerPopup =
  result = ColorPickerPopup(liveTrackingVal: true, handlerType: "color", dropdownSizeVal: none(int), selectedIndexVal: -1,
                            selectedItemVal: newVariant(), searchPromptVal: "Search...")
  dropDownHandlerMap["color"] = proc(dd: DropDown): IDropDownHandler =
    ColorPickerPopupHandler(dropdown: ColorPickerPopup(dd), cachedColor: none(Color))
  setupDropDown(result, "ColorPickerPopup", "DropDown", "Button", "InteractiveComponent")
  result.width = 65.0
  # item-renderer of the Haxe @:xml: a swatch box (label only keeps the normal text height)
  let container = newBox(); container.id = "selectedColorPreviewContainer"; container.percentWidth = 100.0
  let preview = newBox(); preview.id = "selectedColorPreview"; preview.percentWidth = 100.0
  preview.customStyle.backgroundColor = some(0x000000)
  let lbl = newLabel(); lbl.text = ""
  discard preview.addComponent(lbl)
  discard container.addComponent(preview)
  discard result.addComponent(container)
  result.currentColor = initialColor
