## Cultural format definitions for dates, numbers, and monetary separators.

var
  gDateFormatShort*: string = "%d/%m/%Y"
  gDecimalSeparator*: string = "."
  gThousandsSeparator*: string = ","

proc dateFormatShort*(): string {.inline.} = gDateFormatShort
proc `dateFormatShort=`*(val: string) {.inline.} = gDateFormatShort = val

proc decimalSeparator*(): string {.inline.} = gDecimalSeparator
proc `decimalSeparator=`*(val: string) {.inline.} = gDecimalSeparator = val

proc thousandsSeparator*(): string {.inline.} = gThousandsSeparator
proc `thousandsSeparator=`*(val: string) {.inline.} = gThousandsSeparator = val
