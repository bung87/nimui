## Startup configuration options for the UI runtime, windowing, and rendering backend.

import std/tables
import ../util/variant

type
  ToolkitOptions* = ref object of RootObj
    title*: string
    width*: int
    height*: int
    scaleX*: float
    scaleY*: float
    minWidth*, minHeight*: int                ## minimum window size in points (0 = none)
    onCloseRequest*: proc(): bool {.closure.}  ## return false to keep the window open (e.g. unsaved changes)
    onScaleChanged*: proc(oldScale, newScale: float) {.closure.}  ## the window moved to a display with another scale: rebuild size-dependent UI
    backendOptions*: Table[string, Variant]

proc newToolkitOptions*(): ToolkitOptions =
  ToolkitOptions(
    title: "UI Application",
    width: 800,
    height: 600,
    scaleX: 1.0,
    scaleY: 1.0,
    backendOptions: initTable[string, Variant]()
  )
