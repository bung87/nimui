## Composite calendar container with month/year navigation controls and title banner.

import std/options
import ../core/component
export component
import ../core/composite_builder
import ../containers/box
import ../containers/hbox
import ../components/button
import ../components/label
import ../components/stepper
import ../components/calendar
import ../components/date_helpers
import ../layouts/vertical_layout
import ../layouts/layout as layoutMod
import ../events/ui_event
import ../events/mouse_event

const MonthNames* = [
  "January", "February", "March", "April", "May", "June",
  "July", "August", "September", "October", "November", "December"
]

type
  CalendarView* = ref object of Box
    calendar*: Calendar
    monthLabel*: Label
    yearStepper*: Stepper

  CalendarViewBuilder* = ref object of CompositeBuilder

proc newCalendarView*(): CalendarView

# --- forward declarations (auto) ---
proc updateHeader(self: CalendarView)
method create*(self: CalendarViewBuilder)
proc selectedDate*(self: CalendarView): Date {.inline.}
proc `selectedDate=`*(self: CalendarView, d: Date)
proc updateHeader(self: CalendarView) =
  let d = self.calendar.date
  if not self.monthLabel.isNil:
    self.monthLabel.text = MonthNames[d.month - 1] & "  " & $d.year

proc newCalendarViewBuilder*(cv: CalendarView): CalendarViewBuilder =
  CalendarViewBuilder(component: cv)

method create*(self: CalendarViewBuilder) =
  let cv = CalendarView(self.component)
  let now = nowDate()

  let box = newBox()
  box.percentWidth = some(100.0)

  let prevBtn = newButton()
  prevBtn.id = "prev-month"
  discard box.addComponent(prevBtn)

  let hbox = newHBox()
  hbox.horizontalAlign = "center"
  hbox.verticalAlign = "center"
  cv.monthLabel = newLabel()
  cv.monthLabel.id = "current-month"
  cv.monthLabel.text = MonthNames[now.month - 1] & "  " & $now.year
  discard hbox.addComponent(cv.monthLabel)
  cv.yearStepper = newStepper()
  cv.yearStepper.id = "current-year"
  cv.yearStepper.min = some(0.0)
  cv.yearStepper.max = some(float(now.year + 1000))
  cv.yearStepper.pos = float(now.year)
  cv.yearStepper.repeater = false
  discard hbox.addComponent(cv.yearStepper)
  discard box.addComponent(hbox)

  let nextBtn = newButton()
  nextBtn.id = "next-month"
  nextBtn.horizontalAlign = "right"
  discard box.addComponent(nextBtn)
  discard cv.addComponent(box)

  cv.calendar = newCalendar()
  cv.calendar.horizontalAlign = "center"
  discard cv.addComponent(cv.calendar)

  # Events (Haxe CalendarView.Events)
  prevBtn.registerEvent(EventClick, proc(e: MouseEvent) = cv.calendar.previousMonth())
  nextBtn.registerEvent(EventClick, proc(e: MouseEvent) = cv.calendar.nextMonth())
  cv.yearStepper.registerEvent(EventChange, proc(e: UIEvent) =
    if int(cv.yearStepper.pos) > cv.calendar.date.year: cv.calendar.nextYear()
    elif int(cv.yearStepper.pos) < cv.calendar.date.year: cv.calendar.previousYear())
  cv.calendar.registerEvent(EventDateChange, proc(e: UIEvent) = cv.updateHeader())
  cv.calendar.registerEvent(EventChange, proc(e: UIEvent) =
    cv.yearStepper.pos = float(cv.calendar.selectedDate.year)
    cv.dispatch(newUIEvent(EventChange)))
  cv.registerEvent(EventMouseWheel, proc(e: MouseEvent) =
    if e.delta >= 1: cv.calendar.nextMonth() else: cv.calendar.previousMonth())
  cv.updateHeader()

proc newCalendarView*(): CalendarView =
  result = CalendarView(calendar: nil, monthLabel: nil, yearStepper: nil)
  result.layoutFactory = proc(): Layout = newVerticalLayout()
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder = newCalendarViewBuilder(CalendarView(c))
  result.initComponent("CalendarView", "Box")
  result.addTypeClasses("CalendarView", "Box")
  Box(result).registerBoxBehaviours()

proc selectedDate*(self: CalendarView): Date {.inline.} =
  self.calendar.selectedDate

proc `selectedDate=`*(self: CalendarView, d: Date) =
  self.calendar.selectedDate = d
