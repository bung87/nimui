## Generic multi-callback registry keyed by arbitrary string identifiers.

import std/tables
import ./function_array

type
  CallbackMap*[T] = ref object
    map*: Table[string, FunctionArray[T]]

proc newCallbackMap*[T](): CallbackMap[T] =
  CallbackMap[T](map: initTable[string, FunctionArray[T]]())

proc add*[T](self: CallbackMap[T], key: string, callback: proc(param: T) {.closure.}, priority: int = 0): bool =
  var arr: FunctionArray[T]
  var created = false
  if not self.map.hasKey(key):
    arr = newFunctionArray[T]()
    self.map[key] = arr
    created = true
  else:
    arr = self.map[key]

  if not arr.contains(callback):
    discard arr.push(callback, priority)
  created

proc remove*[T](self: CallbackMap[T], key: string, callback: proc(param: T) {.closure.}): bool =
  if not self.map.hasKey(key):
    return false
  let arr = self.map[key]
  let res = arr.remove(callback)
  if arr.len == 0:
    self.map.del(key)
    return true
  res

proc removeAll*[T](self: CallbackMap[T], key: string) =
  self.map.del(key)

proc invoke*[T](self: CallbackMap[T], key: string, param: T) =
  if not self.map.hasKey(key):
    return
  let cloned = self.map[key].copy()
  for listener in cloned.listeners:
    listener.callback(param)

proc invokeAndRemove*[T](self: CallbackMap[T], key: string, param: T) =
  if not self.map.hasKey(key):
    return
  let cloned = self.map[key].copy()
  self.removeAll(key)
  for listener in cloned.listeners:
    listener.callback(param)
