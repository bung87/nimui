## Abstract observable data container backing list views, table views, and tree components.

import ../constants/sort_direction
import ./transformation/item_transformer
import ./data_item

type
  DataSource*[T] = ref object of RootObj
    transformer*: IItemTransformer[T]
    allowCallbacks*: bool
    isChanged*: bool
    onDataSourceChange*: proc() {.closure.}
    onChange*: proc() {.closure.}
    onAdd*: proc(item: T) {.closure.}
    onInsert*: proc(index: int, item: T) {.closure.}
    onUpdate*: proc(index: int, item: T) {.closure.}
    onRemove*: proc(index: int, item: T) {.closure.}
    onClear*: proc() {.closure.}
    filterFn*: proc(index: int, item: T): bool {.closure.}

proc initDataSource*[T](self: DataSource[T], transformer: IItemTransformer[T] = nil) =
  self.transformer = transformer
  self.allowCallbacks = true
  self.isChanged = false

method size*[T](self: DataSource[T]): int {.base.} = 0
method getItem*[T](self: DataSource[T], index: int): T {.base.} = discard
method indexOf*[T](self: DataSource[T], item: T): int {.base.} = -1
method addItem*[T](self: DataSource[T], item: T): int {.base.} = -1
method insertItem*[T](self: DataSource[T], index: int, item: T): T {.base.} = discard
method removeItem*[T](self: DataSource[T], item: T): T {.base.} = discard
method clearData*[T](self: DataSource[T]) {.base.} = discard
method updateItem*[T](self: DataSource[T], index: int, item: T): T {.base.} = discard
method applyFilter*[T](self: DataSource[T], fn: proc(index: int, item: T): bool {.closure.}) {.base.} = discard
method clearFilter*[T](self: DataSource[T]) {.base.} = discard
method sort*[T](self: DataSource[T], fn: proc(a, b: T, dir: SortDirection): int {.closure.}, dir: SortDirection = SortDirection.Ascending) {.base.} = discard

proc notifyChange*[T](self: DataSource[T]) =
  if not self.allowCallbacks:
    self.isChanged = true
    return
  self.isChanged = false
  if not self.onDataSourceChange.isNil:
    self.onDataSourceChange()
  if not self.onChange.isNil:
    self.onChange()

proc add*[T](self: DataSource[T], item: T): int =
  result = self.addItem(item)
  self.notifyChange()
  if self.allowCallbacks and not self.onAdd.isNil:
    self.onAdd(item)

proc insert*[T](self: DataSource[T], index: int, item: T): T =
  result = self.insertItem(index, item)
  self.notifyChange()
  if self.allowCallbacks and not self.onInsert.isNil:
    self.onInsert(index, result)

proc remove*[T](self: DataSource[T], item: T): T =
  let idx = self.indexOf(item)
  result = self.removeItem(item)
  self.notifyChange()
  if self.allowCallbacks and not self.onRemove.isNil:
    self.onRemove(idx, result)

proc removeAt*[T](self: DataSource[T], index: int): T =
  self.remove(self.getItem(index))

proc clear*[T](self: DataSource[T]) =
  let orig = self.allowCallbacks
  self.allowCallbacks = false
  self.clearData()
  self.allowCallbacks = orig
  self.notifyChange()
  if self.allowCallbacks and not self.onClear.isNil:
    self.onClear()
