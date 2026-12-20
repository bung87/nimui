## Interactive monthly calendar grid displaying day buttons with month and year stepping.

import std/[strutils, options]
import ../core/component
export component
import ../core/composite_builder
import ../containers/grid
import ../components/button
import ../layouts/vertical_grid_layout
import ../layouts/layout as layoutMod
import ../events/ui_event
import ../events/mouse_event
import ../events/event_type
import ../behaviours/behaviour
import ../behaviours/data_behaviour
import ../behaviours/default_behaviour
import ../util/variant
import ./date_helpers
export grid

let EventDateChange* = eventType[UIEvent]("datechange")

type
  CalendarLayout* = ref object of VerticalGridLayout

method resizeChildren*(self: CalendarLayout) =
  ## all day buttons become squares of the biggest cell (Haxe Calendar Layout)
  var biggest = 0.0
  for child in self.component.childComponents:
    if child.layout.isNil: continue
    if child.width() > child.layout.paddingLeft() + child.layout.paddingRight() and child.width() > biggest:
      biggest = child.width()
    if child.width() > child.layout.paddingTop() + child.layout.paddingBottom() and child.height() > biggest:
      biggest = child.height()
  if biggest > 0:
    for child in self.component.childComponents:
      child.width = biggest
      child.height = biggest

proc newCalendarLayout*(): CalendarLayout =
  result = CalendarLayout()
  result.columns = 7

type
  Calendar* = ref object of Grid
    dateVal*: Date
    selectedDateVal*: Date

  CalendarBuilder* = ref object of CompositeBuilder

proc newCalendar*(): Calendar

# --- forward declarations (auto) ---
proc updateDays(self: Calendar)
proc previousMonth*(self: Calendar)
proc nextMonth*(self: Calendar)
proc previousYear*(self: Calendar)
proc nextYear*(self: Calendar)
method create*(self: CalendarBuilder)
proc date*(self: Calendar): Date {.inline.}
proc `date=`*(self: Calendar, d: Date)
proc selectedDate*(self: Calendar): Date {.inline.}
proc `selectedDate=`*(self: Calendar, d: Date)
proc updateDays(self: Calendar) =
  let y = self.dateVal.year
  let m = self.dateVal.month
  let startDay = startDayOfWeek(y, m)
  let totalDays = daysInMonth(y, m)

  let prevM = previousMonth(self.dateVal)
  var prevMonthDays = daysInMonth(prevM.year, prevM.month)

  # Reset classes
  for child in self.childComponents:
    child.opacity = 0.3
    child.removeClass("calendar-day")
    child.removeClass("calendar-day-selected")
    child.addClass("calendar-off-day")

  # Previous month days padding
  var pIdx = startDay - 1
  while pIdx >= 0 and pIdx < self.childComponents.len:
    self.childComponents[pIdx].text = $prevMonthDays
    dec prevMonthDays
    dec pIdx

  # Current month days
  for d in 1 .. totalDays:
    let idx = startDay + (d - 1)
    if idx < self.childComponents.len:
      let btn = self.childComponents[idx]
      btn.text = $d
      btn.opacity = 1.0
      btn.removeClass("calendar-off-day")
      btn.addClass("calendar-day")
      if self.selectedDateVal.year == y and self.selectedDateVal.month == m and self.selectedDateVal.day == d:
        btn.addClass("calendar-day-selected")

  # Next month days padding
  var nextDay = 1
  for idx in (startDay + totalDays) ..< self.childComponents.len:
    self.childComponents[idx].text = $nextDay
    inc nextDay

  self.dispatch(newUIEvent(EventDateChange))

proc previousMonth*(self: Calendar) =
  self.dateVal = previousMonth(self.dateVal)
  self.updateDays()

proc nextMonth*(self: Calendar) =
  self.dateVal = nextMonth(self.dateVal)
  self.updateDays()

proc previousYear*(self: Calendar) =
  self.dateVal = previousYear(self.dateVal)
  self.updateDays()

proc nextYear*(self: Calendar) =
  self.dateVal = nextYear(self.dateVal)
  self.updateDays()

proc newCalendarBuilder*(cal: Calendar): CalendarBuilder =
  CalendarBuilder(component: cal)

method create*(self: CalendarBuilder) =
  let cal = Calendar(self.component)
  # Create 42 day cells (6 weeks x 7 days)
  for _ in 0 ..< 42:
    let btn = newButton()
    btn.addClass("calendar-day-button")
    btn.allowFocus = false
    discard cal.addComponent(btn)

proc newCalendar*(): Calendar =
  result = Calendar(
    dateVal: nowDate(),
    selectedDateVal: nowDate()
  )
  result.layoutFactory = proc(): Layout = newCalendarLayout()
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder = newCalendarBuilder(Calendar(c))
  result.initComponent("Calendar", "Grid", "Box")
  result.addTypeClasses("Calendar", "Grid", "Box")
  Box(result).registerBoxBehaviours()

  let selfRef = result
  selfRef.registerEvent(EventClick, proc(e: MouseEvent) =
    for child in selfRef.childComponents:
      if child.hitTest(e.screenX, e.screenY) and child.hasClass("calendar-day"):
        try:
          let d = parseInt(child.text)
          selfRef.selectedDateVal = Date(year: selfRef.dateVal.year, month: selfRef.dateVal.month, day: d)
          selfRef.updateDays()
          selfRef.dispatch(newUIEvent(EventChange))
        except ValueError: discard
        break
  )
  result.updateDays()

proc date*(self: Calendar): Date {.inline.} = self.dateVal
proc `date=`*(self: Calendar, d: Date) =
  self.dateVal = d
  self.updateDays()

proc selectedDate*(self: Calendar): Date {.inline.} = self.selectedDateVal
proc `selectedDate=`*(self: Calendar, d: Date) =
  self.selectedDateVal = d
  self.dateVal = d
  self.updateDays()
  self.dispatch(newUIEvent(EventChange))
