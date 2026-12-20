## Bitwise-combinable dialog button constants and sequence converters.

import std/strutils

type
  DialogButton* = distinct string

# --- forward declarations (auto) ---
proc `$`*(db: DialogButton): string {.inline.}
proc `|`*(lhs, rhs: DialogButton): DialogButton
proc `==`*(lhs, rhs: DialogButton): bool
proc toSeq*(db: DialogButton): seq[DialogButton]
proc `$`*(db: DialogButton): string {.inline.} =
  string(db)

const
  DialogButtonSave*   = DialogButton("{{save}}")
  DialogButtonYes*    = DialogButton("{{yes}}")
  DialogButtonNo*     = DialogButton("{{no}}")
  DialogButtonClose*  = DialogButton("{{close}}")
  DialogButtonOk*     = DialogButton("{{ok}}")
  DialogButtonCancel* = DialogButton("{{cancel}}")
  DialogButtonApply*  = DialogButton("{{apply}}")
  DialogButtonNone*   = DialogButton("")

proc `|`*(lhs, rhs: DialogButton): DialogButton =
  var larr = string(lhs).split('|')
  let rarr = string(rhs).split('|')
  for r in rarr:
    if r notin larr and r.len > 0:
      larr.add(r)
  DialogButton(larr.join("|"))

proc `==`*(lhs, rhs: DialogButton): bool =
  let larr = string(lhs).split('|')
  string(rhs) in larr

proc toSeq*(db: DialogButton): seq[DialogButton] =
  result = @[]
  for part in string(db).split('|'):
    let clean = part.strip()
    if clean.len > 0 and clean != "null":
      result.add(DialogButton(clean))
