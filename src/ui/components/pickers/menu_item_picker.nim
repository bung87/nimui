## ItemPicker whose panel is a Menu (port of haxe.ui.components.pickers.MenuItemPicker).
## Items come from the dataSource ({id,type,text,icon,style}) or from child <menu>/<menuitem>.

import std/[options, strutils]
import ../../core/component
export component
import ../../core/xml_hook
import ../../core/composite_builder
import ../../behaviours/behaviour
import ../../behaviours/data_behaviour
import ../../core/component_root
import ../../containers/box
import ../../containers/menus/menu
import ../../containers/menus/menu_item
import ../../containers/menus/menu_separator
import ../../components/image
import ../../components/label
import ../../events/ui_event
import ../../events/menu_event
import ../../data/data_source
import ../../util/variant
import ./item_picker
export item_picker

type
  MenuItemPicker* = ref object of ItemPicker
    showIconVal: bool
    showTextVal: bool
    iconVal: Variant

  MenuItemPickerBuilder* = ref object of ItemPickerBuilder
    menuPicker*: MenuItemPicker
    menu*: Menu

  MenuItemPickerHandler* = ref object of ItemPickerHandler

  MenuPickerTextBehaviour = ref object of Behaviour

const RendererXml = """<hbox styleName="item-picker-renderer">
    <image id="itemIcon" verticalAlign="center" />
    <label id="itemText" text="Select Item" verticalAlign="center" />
    <box height="100%" styleName="item-picker-trigger-icon-container">
        <image styleName="item-picker-trigger-icon" />
    </box>
</hbox>"""

proc itemIcon(self: MenuItemPicker): Image = findComponent[Image](self, "itemIcon")
proc itemText(self: MenuItemPicker): Label = findComponent[Label](self, "itemText")

proc showIcon*(self: MenuItemPicker): bool = self.showIconVal
proc `showIcon=`*(self: MenuItemPicker, value: bool) =
  self.showIconVal = value
  let i = self.itemIcon()
  if not i.isNil: i.hidden = not value

proc showText*(self: MenuItemPicker): bool = self.showTextVal
proc `showText=`*(self: MenuItemPicker, value: bool) =
  self.showTextVal = value
  if not value:
    let t = self.itemText()
    if not t.isNil: t.text = ""

proc icon*(self: MenuItemPicker): Variant = self.iconVal
proc `icon=`*(self: MenuItemPicker, value: Variant) =
  self.iconVal = value
  if self.showIconVal:
    let i = self.itemIcon()
    if not i.isNil:
      i.resource = value
      i.show()

# Haxe overrides set_text: show the text in the renderer label
method set*(self: MenuPickerTextBehaviour, value: Variant) =
  let p = MenuItemPicker(self.component)
  if p.showTextVal:
    let t = p.itemText()
    if not t.isNil:
      t.text = value.toString()
      t.show()

method get*(self: MenuPickerTextBehaviour): Variant =
  toVariant(MenuItemPicker(self.component).textVal)

# ---------------------------------------------------------------- builder
method create*(self: MenuItemPickerBuilder) =
  procCall self.ItemPickerBuilder.create()
  # @:xml renderer replaces the default one
  let renderer = buildXml(RendererXml)
  discard self.menuPicker.addComponent(renderer)
  self.menu = newMenu()
  self.menu.id = "primaryPickerMenu"
  self.menu.styleNames = self.picker.styleNames
  discard self.menuPicker.addComponent(self.menu)

proc isMenuPart(child: Component): bool =
  child of Menu or child of MenuItem or child of MenuSeparator

method addComponent*(self: MenuItemPickerBuilder, child: Component): Component =
  if child.id != "primaryPickerMenu" and child.isMenuPart():
    if child of Menu:
      child.addClass("menuitempicker")
      child.addClass("secondary-menu")
      child.styleNames = self.picker.styleNames
    discard self.menu.addComponent(child)
    return child
  procCall self.ItemPickerBuilder.addComponent(child)

method addComponentAt*(self: MenuItemPickerBuilder, child: Component, index: int): Component =
  if child.id != "primaryPickerMenu" and child.isMenuPart():
    discard self.menu.addComponentAt(child, index)
    return child
  procCall self.ItemPickerBuilder.addComponentAt(child, index)

# ---------------------------------------------------------------- handler
proc truthy(v: Variant, name: string): bool =
  if v.isNull or v.kind != vkObject or not v.hasField(name): return false
  v.getField(name).toString() == "true"

method onPanelSelection*(self: MenuItemPickerHandler, event: UIEvent) =
  let mp = MenuItemPicker(self.picker)
  let menuEvent = MenuEvent(event)
  event.relatedComponent = menuEvent.menuItem
  let item = MenuItem(menuEvent.menuItem)
  if item.userData.truthy("useIcon"): mp.icon = item.behaviours.get("icon")
  if item.userData.truthy("useText"): mp.text = item.text

proc fieldStr(item: Variant, name: string): string =
  if item.kind == vkObject and item.hasField(name): item.getField(name).toString() else: ""

method applyDataSource*(self: MenuItemPickerHandler, ds: DataSource[Variant]) =
  if ds.isNil: return
  let builder = MenuItemPickerBuilder(self.picker.compositeBuilder)
  let selfRef = self
  ds.onChange = proc() = selfRef.applyDataSource(selfRef.picker.dataSource)
  for i in 0 ..< ds.size:
    let existing: Component = (if i < builder.menu.childComponents.len: builder.menu.childComponents[i] else: nil)
    let item = ds.getItem(i)
    var typ = item.fieldStr("type")
    if typ.len == 0: typ = item.fieldStr("id")
    if existing.isNil:
      if typ in ["separator", "menu-separator"]:
        discard self.picker.addComponentAt(newMenuSeparator(), i)
      else:
        let mi = newMenuItem()
        mi.text = item.fieldStr("text")
        mi.behaviours.set("icon", toVariant(item.fieldStr("icon")))
        mi.id = item.fieldStr("id")
        mi.userData = item
        let st = item.fieldStr("style")
        if st.len > 0: mi.applyInlineStyle(st)
        discard self.picker.addComponentAt(mi, i)
    elif existing of MenuItem and typ != "separator":
      let mi = MenuItem(existing)
      mi.text = item.fieldStr("text")
      mi.behaviours.set("icon", toVariant(item.fieldStr("icon")))
      mi.id = item.fieldStr("id")
      mi.userData = item

proc newMenuItemPicker*(): MenuItemPicker =
  result = MenuItemPicker(selectionType: "dropPanel", panelPosition: "auto", panelOrigin: "auto",
                          panelWidth: none(float), panelSelectionEventName: "menuselected",
                          showIconVal: true, showTextVal: true, iconVal: newVariant())
  result.handlerFactory = proc(): ItemPickerHandler = MenuItemPickerHandler()
  result.builderFactory = proc(ip: ItemPicker): ItemPickerBuilder =
    let b = MenuItemPickerBuilder(menuPicker: MenuItemPicker(ip))
    initItemPickerBuilder(b, ip)
    b
  setupItemPicker(result, "MenuItemPicker", "ItemPicker", "InteractiveComponent")
  result.behaviours.register("text", proc(c: ComponentRoot): Behaviour =
    let b = MenuPickerTextBehaviour(); b.initBehaviour(c); b)
