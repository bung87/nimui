## Low-level base for event lifecycle management.

type
  EventBase* = ref object of RootObj
    canceled*: bool

method cancel*(self: EventBase) {.base.} =
  self.canceled = true
