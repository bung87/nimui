## Type-safe event identifier parameterized by the specific UIEvent subtype.

type
  EventType*[T] = distinct string

proc `$`*[T](e: EventType[T]): string {.inline.} =
  string(e)

proc `==`*[T](a, b: EventType[T]): bool {.inline.} =
  string(a) == string(b)

proc `==`*[T](a: EventType[T], b: string): bool {.inline.} =
  string(a) == b

proc `==`*[T](a: string, b: EventType[T]): bool {.inline.} =
  a == string(b)

converter toString*[T](e: EventType[T]): string {.inline.} =
  string(e)

proc eventType*[T](name: string): EventType[T] {.inline.} =
  EventType[T](name)
