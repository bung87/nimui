import ./ui_event
import ./event_type
export ui_event

type
  ThemeEvent* = ref object of UIEvent

let
  EventThemeChanged* = eventType[ThemeEvent]("themechanged")
