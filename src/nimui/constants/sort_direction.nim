## Sort ordering direction.

import std/strutils

type
  SortDirection* {.pure.} = enum
    Ascending = "asc"
    Descending = "desc"

proc parseSortDirection*(value: string): SortDirection =
  case value.toLowerAscii()
  of "asc", "ascending": SortDirection.Ascending
  of "desc", "descending": SortDirection.Descending
  else:
    raise newException(ValueError, "Invalid sort direction: " & value)

proc tryParseSortDirection*(value: string, outVal: var SortDirection): bool =
  case value.toLowerAscii()
  of "asc", "ascending":
    outVal = SortDirection.Ascending
    true
  of "desc", "descending":
    outVal = SortDirection.Descending
    true
  else:
    false
