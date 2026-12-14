## Event dispatched upon dynamic language and locale changes.

import ../events/ui_event
import ../events/event_type

let EventLocaleChanged* = eventType[UIEvent]("localeChanged")
