## CSS @import rule referencing external style files.

type
  ImportElement* = ref object
    url*: string

proc newImportElement*(url: string): ImportElement =
  ImportElement(url: url)
