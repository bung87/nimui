## ItemPicker presenting a ListView in its panel (port of haxe.ui.components.pickers.ListItemPicker).

import std/options
import ../../core/component
export component
import ../../containers/box
import ../../core/item_renderer as irMod
import ../../containers/list_view
import ../../events/ui_event
import ../../data/data_source
import ../../util/variant
import ./item_picker
export item_picker

type
  ListItemPicker* = ref object of ItemPicker
    selectedIndex*: int
    selectedItem*: Variant
    listView*: ListView

  ListItemPickerHandler* = ref object of ItemPickerHandler

proc lip(self: ItemPickerHandler): ListItemPicker = ListItemPicker(self.picker)

proc showSelection(self: ItemPickerHandler) =
  let p = self.lip
  let r = self.renderer.findComponent[:ItemRenderer]()
  if not r.isNil: r.data = p.listView.selectedItem

method applyDataSource*(self: ListItemPickerHandler, ds: DataSource[Variant]) =
  let p = self.lip
  p.listView.dataSource = ds
  if p.selectedIndex != -1:
    p.listView.selectedIndex = p.selectedIndex
    self.showSelection()

method onPanelSelection*(self: ListItemPickerHandler, event: UIEvent) =
  let p = self.lip
  p.selectedIndex = p.listView.selectedIndex
  p.selectedItem = p.listView.selectedItem
  self.showSelection()

proc newListItemPicker*(): ListItemPicker =
  result = ListItemPicker(selectionType: "dropPanel", panelPosition: "auto", panelOrigin: "auto",
                          panelWidth: none(float), selectedIndex: 0, selectedItem: newVariant())
  result.handlerFactory = proc(): ItemPickerHandler = ListItemPickerHandler()
  setupItemPicker(result, "ListItemPicker", "ItemPicker", "InteractiveComponent")
  result.panelSelectionEvent = "change"
  let lv = newListView()
  lv.id = "listView"
  lv.applyInlineStyle("border:none;border-radius:0px;")
  result.listView = lv
  discard result.addComponent(lv)
