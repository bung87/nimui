## OptionStepper cycling through months/years (port of haxe.ui.components.MonthStepper; months are 0-based).

import std/[options, times, strutils]
import ../components/label
import ../animation/animation_tools
import ../locale/locale_manager as lm
import ../util/date_util
import ../util/variant
import ../events/ui_event
import ./option_stepper
export option_stepper

type
  MonthStepper* = ref object of OptionStepper
    selectedMonthVal*: Option[int]
    selectedYearVal*: Option[int]
    allowFutureDatesVal*: bool
    maxDate*: Option[DateTime]
    minDate*: Option[DateTime]

const EnglishMonths = ["January", "February", "March", "April", "May", "June", "July",
                       "August", "September", "October", "November", "December"]

proc monthName(i: int): string =
  let key = MonthNames[i].replace("{{", "").replace("}}", "")
  let s = lm.instance().lookupString(key)
  if s.len == 0 or s == key or s == MonthNames[i]: EnglishMonths[i] else: s

proc updateSelectedMonth(self: MonthStepper) =
  if self.selectedMonthVal.isNone or self.selectedYearVal.isNone: return
  let value = findComponent[Label](self, "value")
  if not value.isNil:
    value.text = monthName(self.selectedMonthVal.get()) & ", " & $self.selectedYearVal.get()

proc selectedMonth*(self: MonthStepper): int = self.selectedMonthVal.get(0)
proc `selectedMonth=`*(self: MonthStepper, v: int) =
  if self.selectedMonthVal != some(v):
    self.selectedMonthVal = some(v)
    self.updateSelectedMonth()
proc selectedYear*(self: MonthStepper): int = self.selectedYearVal.get(0)
proc `selectedYear=`*(self: MonthStepper, v: int) =
  if self.selectedYearVal != some(v):
    self.selectedYearVal = some(v)
    self.updateSelectedMonth()

proc allowFutureDates*(self: MonthStepper): bool = self.allowFutureDatesVal
proc `allowFutureDates=`*(self: MonthStepper, v: bool) =
  self.allowFutureDatesVal = v
  if v: self.maxDate = none(DateTime)
  else:
    let n = now()
    self.maxDate = some(dateTime(n.year, n.month, MonthdayRange(DaysInMonth[int(n.month) - 1]), 23, 59, 59))

method incrementValue*(self: MonthStepper) =
  var dispatchEvent = true
  var m = self.selectedMonth + 1
  var y = self.selectedYear
  if m > 11:
    m = 0
    inc y
  if self.maxDate.isSome:
    let md = self.maxDate.get()
    if y > md.year or (y == md.year and m > int(md.month) - 1):
      m = self.selectedMonth
      y = self.selectedYear
      dispatchEvent = false
      discard shake(self)
  self.selectedMonth = m
  self.selectedYear = y
  if dispatchEvent: self.dispatch(newUIEvent(EventChange))

method deincrementValue*(self: MonthStepper) =
  var m = self.selectedMonth - 1
  var y = self.selectedYear
  if m < 0:
    m = 11
    dec y
  self.selectedMonth = m
  self.selectedYear = y
  self.dispatch(newUIEvent(EventChange))

proc newMonthStepper*(): MonthStepper =
  result = MonthStepper(allowFutureDatesVal: true)
  result.setupOptionStepper("MonthStepper", "OptionStepper", "InteractiveComponent")
  let n = now()
  result.selectedMonth = int(n.month) - 1
  result.selectedYear = n.year
