## Data records describing themes, style rules, image assets, and CSS variable dictionaries.

import std/tables

type
  ThemeEntry* = object
    resourceId*: string
    priority*: float
    styleData*: string

  ThemeImageEntry* = object
    id*: string
    resourceId*: string
    priority*: float

  Theme* = ref object
    name*: string
    parent*: string
    styles*: seq[ThemeEntry]
    images*: seq[ThemeImageEntry]
    vars*: Table[string, string]

proc newTheme*(name: string, parent: string = ""): Theme =
  Theme(
    name: name,
    parent: parent,
    styles: @[],
    images: @[],
    vars: initTable[string, string]()
  )
