## Doubly-linked list backed DataSource for O(1) arbitrary insertions.

import std/lists
import ./data_source
import ./transformation/item_transformer
export data_source

type
  ListDataSource*[T] = ref object of DataSource[T]
    list*: SinglyLinkedList[T]

proc newListDataSource*[T](transformer: IItemTransformer[T] = nil): ListDataSource[T] =
  result = ListDataSource[T](list: initSinglyLinkedList[T]())
  result.initDataSource(transformer)

method size*[T](self: ListDataSource[T]): int =
  var count = 0
  for _ in self.list:
    inc count
  count

method getItem*[T](self: ListDataSource[T], index: int): T =
  var i = 0
  for val in self.list:
    if i == index:
      return val
    inc i
  raise newException(IndexDefect, "Index out of bounds")

method addItem*[T](self: ListDataSource[T], item: T): int =
  self.list.append(item)
  self.size() - 1

method clearData*[T](self: ListDataSource[T]) =
  self.list = initSinglyLinkedList[T]()
