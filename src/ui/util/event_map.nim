## Event dispatcher registry mapping event types to prioritized listeners.

import std/tables
import ./function_array
import ./listener
import ./variant
import ../events/ui_event
import ../events/event_type

type
  EventMap* = ref object
    map*: Table[string, FunctionArray[UIEvent]]

proc newEventMap*(): EventMap =
  EventMap()   # the table allocates on first use (most components never register events)

proc add*[T: UIEvent](self: EventMap, `type`: EventType[T], listener: proc(e: T) {.closure.}, priority: int = 0): bool =
  let key = string(`type`)
  var arr: FunctionArray[UIEvent]
  var created = false

  if not self.map.hasKey(key):
    arr = newFunctionArray[UIEvent]()
    self.map[key] = arr
    created = true
  else:
    arr = self.map[key]

  let wrapper = proc(e: UIEvent) {.closure.} =
    listener(T(e))

  discard arr.pushWithId(wrapper, priority, procId(listener), envId(listener))
  created

proc remove*[T: UIEvent](self: EventMap, `type`: EventType[T], listener: proc(e: T) {.closure.}): bool =
  let key = string(`type`)
  if not self.map.hasKey(key):
    return false

  let arr = self.map[key]
  var removed = false
  for i in countdown(arr.len - 1, 0):
    let cur = arr.listeners[i]
    if cur.origProc == procId(listener) and cur.origEnv == envId(listener):
      arr.listeners.delete(i)
      removed = true

  if arr.len == 0:
    self.map.del(key)
    return true
  removed

proc has*[T: UIEvent](self: EventMap, `type`: EventType[T], listener: proc(e: T) {.closure.}): bool =
  ## Haxe `hasEvent(type, listener)`: is exactly this listener registered for the type?
  let key = string(`type`)
  if not self.map.hasKey(key): return false
  for cur in self.map[key].listeners:
    if cur.origProc == procId(listener) and cur.origEnv == envId(listener): return true
  false

proc invoke*[T: UIEvent](self: EventMap, `type`: EventType[T], event: T, target: ComponentRoot = nil) =
  if event.bubble and event.targetRef.isNil:
    event.targetRef = target

  let key = string(`type`)
  if not self.map.hasKey(key):
    return

  let original = self.map[key]
  let clonedList = original.copy()

  for listener in clonedList.listeners:
    if event.canceled:
      break
    let c = event.clone()
    if c.targetRef.isNil:
      c.targetRef = target
    listener.callback(c)
    event.copyFrom(c)
    event.canceled = c.canceled

proc listenerCount*[T: UIEvent](self: EventMap, `type`: EventType[T]): int =
  let key = string(`type`)
  if self.map.hasKey(key): self.map[key].len else: 0

proc removeAll*(self: EventMap) =
  self.map.clear()
