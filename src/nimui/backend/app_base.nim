## Application lifecycle coordinator managing event pumps, icon, and main loop.

import ../events/ui_event
import ../backend/toolkit_options
import ../util/event_map

type
  AppBase* = ref object of RootObj
    events*: EventMap
    options*: ToolkitOptions
    icon*: string

proc newAppBase*(): AppBase =
  AppBase(
    events: newEventMap(),
    options: newToolkitOptions(),
    icon: ""
  )

method init*(self: AppBase, onReady: proc() {.closure.}) {.base.} =
  onReady()

method start*(self: AppBase) {.base.} =
  discard

method exit*(self: AppBase) {.base.} =
  discard
