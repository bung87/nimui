# Tables: editable cells and row headers

## Editable cells (item-renderer pattern)
Haxe's `ItemRenderer.onItemChange` is ported: an input component inside a row renderer writes its value back into the
row's data (the field named like the component's `id`) and the list/table gets `EventItemComponentEvent` /
`EventItemComponentChangeEvent` (`ItemEvent.itemIndex`, `.source`, `.itemData`). So a cell is editable by giving the column
a template with an input component:

```xml
<tableview id="grid" width="320" height="130">
  <header><column id="name" text="Name"/><column id="age" text="Age"/><column id="ok" text="OK"/></header>
  <item-renderer verticalAlign="center"><textfield id="name" width="100%"/></item-renderer>
  <item-renderer verticalAlign="center"><label id="age" width="100%"/></item-renderer>
  <item-renderer verticalAlign="center"><checkbox id="ok"/></item-renderer>
  <data><item name="Ann" age="31" ok="false"/> ...</data>
</tableview>
```
```nim
grid.registerEvent(EventItemComponentChangeEvent, proc(e: ItemEvent) =
  echo "row ", e.itemIndex, " field ", e.source.id, " is now ", e.itemData.getField(e.source.id).toString())
```
`tableview.dataSource.getItem(i)` already holds the edited value when the event fires. Text inputs (`textfield`, `textarea`)
use their text as the value. Pushing data into the cells does not count as an edit. Click-to-edit (a label that turns into
an editor) is not built in: use an always-visible input component, or swap the template yourself.

## Row header
`newRowHeader(table, width, labelFor)` (module `nimui/containers/row_header`) returns a VBox with the row labels (row numbers
by default). Put it left of the table in an `hbox` of the same height; it stays in place while the table scrolls
horizontally, follows the vertical scroll, and the mouse wheel over it scrolls the table. Rows must have a uniform height
(the height of the table's first rendered row is used and re-measured when it changes).
```nim
let rh = newRowHeader(grid, 48.0)                 # 1, 2, 3 ...
# let rh = newRowHeader(grid, 60.0, proc(i: int): string = ids[i])
discard row.addComponent(rh); discard row.addComponent(grid)
```
Limits: not available from XML yet; the label list uses the default list border/style (style it with `.listview` rules via
`rh.addClass(...)` on the list if needed).
