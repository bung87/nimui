## System platform detection, keycodes, metrics, and high-resolution timer.

import std/times

const
  KeyCodeTab*    = 9
  KeyCodeUp*     = 38
  KeyCodeDown*   = 40
  KeyCodeLeft*   = 37
  KeyCodeRight*  = 39
  KeyCodeSpace*  = 32
  KeyCodeEnter*  = 13
  KeyCodeEscape* = 27

type
  PlatformBase* = ref object of RootObj

proc isWindows*(self: PlatformBase): bool {.inline.} =
  defined(windows)

proc isLinux*(self: PlatformBase): bool {.inline.} =
  defined(linux)

proc isMac*(self: PlatformBase): bool {.inline.} =
  defined(macosx)

proc isMobile*(self: PlatformBase): bool {.inline.} =
  defined(android) or defined(ios)

method getMetric*(self: PlatformBase, id: string): float {.base.} =
  case id
  of "platform.metrics.vscroll.width": 15.0
  of "platform.metrics.hscroll.height": 15.0
  else: 0.0

method getColor*(self: PlatformBase, id: string): int {.base.} =
  -1

method getSystemLocale*(self: PlatformBase): string {.base.} =
  "en_US"

proc perf*(self: PlatformBase): float {.inline.} =
  ## High-resolution timestamp in milliseconds.
  epochTime() * 1000.0

proc getKeyCode*(self: PlatformBase, keyId: string): int =
  case keyId
  of "tab": KeyCodeTab
  of "up": KeyCodeUp
  of "down": KeyCodeDown
  of "left": KeyCodeLeft
  of "right": KeyCodeRight
  of "space": KeyCodeSpace
  of "enter": KeyCodeEnter
  of "escape": KeyCodeEscape
  else:
    if keyId.len > 0: ord(keyId[0]) else: 0
