## Row header for a TableView: a fixed column of row labels (row numbers by default) that stays in place while the
## table scrolls horizontally and follows its vertical scroll. Not part of Haxe's HaxeUI.
##
##   let table = ...                                  # a TableView with fixed-height rows
##   let rh = newRowHeader(table, 48.0)               # or newRowHeader(table, 60, proc(i: int): string = ids[i])
##   hbox.addComponent(rh); hbox.addComponent(table)  # header to the left of the table, same height
##
## It is a VBox: [spacer as tall as the table header] + [virtual ListView of labels without scrollbars]. The row
## height is measured from the table's first rendered row (rebuilt when it changes); the label list follows the table's
## data source size and scroll position (mouse wheel over the header scrolls the table).
import std/options
import ../core/component
import ../core/item_renderer
import ../constants/scroll_policy
import ../data/array_data_source
import ../data/data_source
import ../util/variant
import ../util/timer
import ../events/ui_event
import ../events/mouse_event
import ../components/label
import ../components/horizontal_scroll
import ./box
import ./vbox
import ./list_view
import ./scroll_view
import ./table_view
export vbox

type
  RowHeaderState = ref object
    table: TableView
    root: VBox
    spacer: Box
    list: ListView
    ds: ArrayDataSource[Variant]
    rowH: float
    labelFor: proc(i: int): string {.closure.}
    timer: Timer

proc firstRowHeight(table: TableView): float =
  var h = 0.0
  proc visit(c: Component, depth: int) =
    if h > 0.0 or depth > 6: return
    if c of CompoundItemRenderer and c.height() > 0.0:
      h = c.height(); return
    for ch in c.childComponents: visit(ch, depth + 1)
  visit(table, 0)
  h

proc makeTemplate(rowH: float): proc(): ItemRenderer {.closure.} =
  result = proc(): ItemRenderer =
    let r = newItemRenderer()
    r.height = rowH
    r.allowHover = false
    let lbl = newLabel()
    lbl.id = "text"
    lbl.percentWidth = some(100.0)
    lbl.verticalAlign = "center"
    lbl.horizontalAlign = "center"
    discard r.addComponent(lbl)
    r

proc rebuildList(s: RowHeaderState) =
  if not s.list.isNil:
    discard s.root.removeComponent(s.list)
  let lv = newListView()
  lv.percentWidth = some(100.0)
  lv.height = max(0.0, s.table.height() - s.table.header.height())
  lv.verticalScrollPolicy = ScrollPolicy.Never
  lv.horizontalScrollPolicy = ScrollPolicy.Never
  setRendererTemplate(lv, makeTemplate(s.rowH))
  s.ds = newArrayDataSource[Variant]()
  lv.dataSource = s.ds
  s.list = lv
  discard s.root.addComponent(lv)

proc sync(s: RowHeaderState) =
  if s.table.isNil or s.table.isDisposed or s.root.isDisposed: return
  let hh = s.table.header.height()
  if s.spacer.height() != hh: s.spacer.height = hh
  let h = firstRowHeight(s.table)
  if h > 0.0 and (s.list.isNil or abs(h - s.rowH) > 0.5):
    s.rowH = h
    s.rebuildList()
  if s.list.isNil: return
  let n = s.table.dataSource.size()
  if s.ds.size() != n:        # row count changed: new labels (the data source is replaced in one go, not item by item)
    var items: seq[Variant]
    for i in 0 ..< n: items.add toVariant(s.labelFor(i))
    s.ds = fromSeq[Variant](items)
    s.list.dataSource = s.ds
  let hs = findComponent[HorizontalScroll](s.table, "", recursive = false)
  let viewH = max(0.0, s.table.height() - hh - (if not hs.isNil and not hs.hidden: hs.height() else: 0.0))
  if abs(s.list.height() - viewH) > 0.5: s.list.height = viewH
  if s.list.vscrollPos != s.table.vscrollPos: s.list.vscrollPos = s.table.vscrollPos

proc newRowHeader*(table: TableView, width: float = 48.0, labelFor: proc(i: int): string {.closure.} = nil): VBox =
  let s = RowHeaderState(table: table, labelFor: labelFor)
  if s.labelFor.isNil: s.labelFor = proc(i: int): string = $(i + 1)
  let root = newVBox()
  root.width = width
  root.height = table.height()
  root.customStyle.verticalSpacing = some(0.0)
  s.root = root
  s.spacer = newBox()
  s.spacer.percentWidth = some(100.0)
  s.spacer.addClass("rowheader-corner")
  discard root.addComponent(s.spacer)
  # the wheel over the header scrolls the table
  root.registerEvent(EventMouseWheel, proc(e: MouseEvent) =
    table.vscrollPos = table.vscrollPos - e.delta * 20.0)
  # follow the table every frame while it can change (scrolling, resizing, data changes); cheap when nothing moved
  s.timer = newTimer(16, proc() =
    if s.root.isDisposed: s.timer.stop(); return
    s.sync())
  s.sync()
  root
