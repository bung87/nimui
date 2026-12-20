## Calendar date representation and month/year arithmetic utilities.

import std/[times, strutils, math]

type
  Date* = object
    year*: int
    month*: int ## 1..12
    day*: int   ## 1..31

# --- forward declarations (auto) ---
proc nowDate*(): Date
proc daysInMonth*(year, month: int): int
proc startDayOfWeek*(year, month: int): int
proc previousMonth*(d: Date): Date
proc nextMonth*(d: Date): Date
proc previousYear*(d: Date): Date
proc nextYear*(d: Date): Date
proc format*(d: Date): string
proc parseDate*(s: string): Date
proc `==`*(a, b: Date): bool {.inline.}
proc nowDate*(): Date =
  let dt = now()
  Date(year: dt.year, month: int(dt.month), day: dt.monthday)

proc daysInMonth*(year, month: int): int =
  case month
  of 2:
    if (year mod 400 == 0) or ((year mod 100 != 0) and (year mod 4 == 0)): 29 else: 28
  of 4, 6, 9, 11: 30
  else: 31

proc startDayOfWeek*(year, month: int): int =
  ## Returns day of week for the 1st of the month (0 = Sunday, 1 = Monday ... 6 = Saturday)
  let dt = initDateTime(1, Month(month), year, 0, 0, 0, utc())
  int(dt.weekday)

proc previousMonth*(d: Date): Date =
  var y = d.year
  var m = d.month - 1
  if m < 1:
    m = 12
    dec y
  let maxD = daysInMonth(y, m)
  Date(year: y, month: m, day: min(d.day, maxD))

proc nextMonth*(d: Date): Date =
  var y = d.year
  var m = d.month + 1
  if m > 12:
    m = 1
    inc y
  let maxD = daysInMonth(y, m)
  Date(year: y, month: m, day: min(d.day, maxD))

proc previousYear*(d: Date): Date =
  let y = d.year - 1
  let maxD = daysInMonth(y, d.month)
  Date(year: y, month: d.month, day: min(d.day, maxD))

proc nextYear*(d: Date): Date =
  let y = d.year + 1
  let maxD = daysInMonth(y, d.month)
  Date(year: y, month: d.month, day: min(d.day, maxD))

proc format*(d: Date): string =
  $d.year & "-" & (if d.month < 10: "0" else: "") & $d.month & "-" & (if d.day < 10: "0" else: "") & $d.day

proc parseDate*(s: string): Date =
  let parts = s.split('-')
  if parts.len == 3:
    try:
      return Date(year: parseInt(parts[0]), month: parseInt(parts[1]), day: parseInt(parts[2]))
    except ValueError: discard
  nowDate()

proc `==`*(a, b: Date): bool {.inline.} =
  a.year == b.year and a.month == b.month and a.day == b.day
