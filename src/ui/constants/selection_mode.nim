## Determines selection semantics for composite item views (lists, tables, trees).

import std/strutils

type
  SelectionMode* {.pure.} = enum
    Disabled = "disabled"
    OneItem = "one-item"
    OneItemRepeated = "one-item-repeated"
    Multiple = "multiple"
    MultipleClickModifierKey = "multiple-click-modifier-key"
    MultipleModifierKey = "multiple-modifier-key"
    MultipleLongPress = "multiple-long-press"

proc parseSelectionMode*(value: string): SelectionMode =
  ## Parses a string into a SelectionMode enum (case-insensitive).
  case value.toLowerAscii()
  of "disabled": SelectionMode.Disabled
  of "one-item", "oneitem": SelectionMode.OneItem
  of "one-item-repeated", "oneitemrepeated": SelectionMode.OneItemRepeated
  of "multiple": SelectionMode.Multiple
  of "multiple-click-modifier-key", "multipleclickmodifierkey": SelectionMode.MultipleClickModifierKey
  of "multiple-modifier-key", "multiplemodifierkey": SelectionMode.MultipleModifierKey
  of "multiple-long-press", "multiplelongpress": SelectionMode.MultipleLongPress
  else:
    raise newException(ValueError, "Invalid selection mode: " & value)

proc tryParseSelectionMode*(value: string, outVal: var SelectionMode): bool =
  case value.toLowerAscii()
  of "disabled":
    outVal = SelectionMode.Disabled
    true
  of "one-item", "oneitem":
    outVal = SelectionMode.OneItem
    true
  of "one-item-repeated", "oneitemrepeated":
    outVal = SelectionMode.OneItemRepeated
    true
  of "multiple":
    outVal = SelectionMode.Multiple
    true
  of "multiple-click-modifier-key", "multipleclickmodifierkey":
    outVal = SelectionMode.MultipleClickModifierKey
    true
  of "multiple-modifier-key", "multiplemodifierkey":
    outVal = SelectionMode.MultipleModifierKey
    true
  of "multiple-long-press", "multiplelongpress":
    outVal = SelectionMode.MultipleLongPress
    true
  else:
    false
