## Fast contiguous sequence-backed DataSource.

import std/algorithm
import ./data_source
import ./transformation/item_transformer
import ../constants/sort_direction
export data_source

type
  ArrayDataSource*[T] = ref object of DataSource[T]
    items*: seq[T]
    filteredItems*: seq[T]
    hasFilter*: bool

proc newArrayDataSource*[T](transformer: IItemTransformer[T] = nil): ArrayDataSource[T] =
  result = ArrayDataSource[T](items: @[], filteredItems: @[], hasFilter: false)
  result.initDataSource(transformer)

proc fromSeq*[T](source: seq[T], transformer: IItemTransformer[T] = nil): ArrayDataSource[T] =
  result = newArrayDataSource[T](transformer)
  result.items = source

method size*[T](self: ArrayDataSource[T]): int =
  if self.hasFilter: self.filteredItems.len else: self.items.len

method getItem*[T](self: ArrayDataSource[T], index: int): T =
  if self.hasFilter: self.filteredItems[index] else: self.items[index]

method indexOf*[T](self: ArrayDataSource[T], item: T): int =
  let pool = if self.hasFilter: self.filteredItems else: self.items
  for i in 0 ..< pool.len:
    if pool[i] == item: return i
  -1

method addItem*[T](self: ArrayDataSource[T], item: T): int =
  self.items.add(item)
  result = self.items.len - 1
  if self.hasFilter and not self.filterFn.isNil:
    if self.filterFn(result, item):
      self.filteredItems.add(item)

method insertItem*[T](self: ArrayDataSource[T], index: int, item: T): T =
  self.items.insert(item, index)
  if self.hasFilter and not self.filterFn.isNil:
    if self.filterFn(index, item):
      self.filteredItems.insert(item, index)
  item

method removeItem*[T](self: ArrayDataSource[T], item: T): T =
  let idx = self.items.find(item)
  if idx != -1:
    self.items.delete(idx)
  if self.hasFilter:
    let fidx = self.filteredItems.find(item)
    if fidx != -1:
      self.filteredItems.delete(fidx)
  item

method clearData*[T](self: ArrayDataSource[T]) =
  self.items.setLen(0)
  self.filteredItems.setLen(0)

method updateItem*[T](self: ArrayDataSource[T], index: int, item: T): T =
  if self.hasFilter:
    self.filteredItems[index] = item
  else:
    self.items[index] = item
  item

method applyFilter*[T](self: ArrayDataSource[T], fn: proc(index: int, item: T): bool {.closure.}) =
  self.filterFn = fn
  self.hasFilter = true
  self.filteredItems.setLen(0)
  for i in 0 ..< self.items.len:
    if fn(i, self.items[i]):
      self.filteredItems.add(self.items[i])
  self.notifyChange()

method clearFilter*[T](self: ArrayDataSource[T]) =
  self.hasFilter = false
  self.filterFn = nil
  self.filteredItems.setLen(0)
  self.notifyChange()

method sort*[T](self: ArrayDataSource[T], fn: proc(a, b: T, dir: SortDirection): int {.closure.}, dir: SortDirection = SortDirection.Ascending) =
  let comp = proc(a, b: T): int = fn(a, b, dir)
  self.items.sort(comp)
  if self.hasFilter:
    self.filteredItems.sort(comp)
  self.notifyChange()
