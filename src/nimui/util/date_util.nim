## Calendar and date format utilities.

const
  DaysInMonth*: array[12, int] = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
  DayNames*: array[7, string] = [
    "{{sunday}}", "{{monday}}", "{{tuesday}}", "{{wednesday}}",
    "{{thursday}}", "{{friday}}", "{{saturday}}"
  ]
  ShortDayNames*: array[7, string] = [
    "{{sun}}", "{{mon}}", "{{tues}}", "{{wed}}", "{{thur}}", "{{fri}}", "{{sat}}"
  ]
  MonthNames*: array[12, string] = [
    "{{january}}", "{{february}}", "{{march}}", "{{april}}", "{{may}}", "{{june}}",
    "{{july}}", "{{august}}", "{{september}}", "{{october}}", "{{november}}", "{{december}}"
  ]
  ShortMonthNames*: array[12, string] = [
    "{{jan}}", "{{feb}}", "{{mar}}", "{{apr}}", "{{may}}", "{{jun}}",
    "{{jul}}", "{{aug}}", "{{sep}}", "{{oct}}", "{{nov}}", "{{dec}}"
  ]

proc isLeapYear*(year: int): bool {.inline.} =
  (year mod 4 == 0 and year mod 100 != 0) or (year mod 400 == 0)

proc daysInMonth*(month: int, year: int = 0): int {.inline.} =
  ## Returns the number of days in the month (month is 1-indexed: 1 = January).
  if month == 2 and year != 0 and isLeapYear(year):
    return 29
  if month >= 1 and month <= 12:
    return DaysInMonth[month - 1]
  0
