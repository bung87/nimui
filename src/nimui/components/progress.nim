## Progress bar component tracking percentage completion with indeterminate mode support.

import std/options
import ../util/variant
import ../behaviours/behaviour
import ../behaviours/default_behaviour
import ../behaviours/value_behaviour
import ./range
export default_behaviour
export value_behaviour
export range

type
  Progress* = ref object of Range
    isIndeterminate*: bool

proc newProgress*(): Progress

type
  ProgressPosBehaviour* = ref object of DefaultBehaviour

# --- forward declarations (auto) ---
method get*(self: ProgressPosBehaviour): Variant
method set*(self: ProgressPosBehaviour, value: Variant)
proc pos*(self: Progress): float {.inline.}
proc `pos=`*(self: Progress, val: float) {.inline.}
proc indeterminate*(self: Progress): bool {.inline.}
proc `indeterminate=`*(self: Progress, val: bool) {.inline.}
method get*(self: ProgressPosBehaviour): Variant =
  toVariant(Range(self.component).endVal)

method set*(self: ProgressPosBehaviour, value: Variant) =
  Range(self.component).end = value.toNumber()

type
  ProgressIndeterminateBehaviour* = ref object of ValueBehaviour

method set*(self: ProgressIndeterminateBehaviour, value: Variant) =
  if value == self.value: return
  procCall self.ValueBehaviour.set(value)
  let p = Progress(self.component)
  p.isIndeterminate = value.toBool()
  if p.isIndeterminate:
    p.addClass(":indeterminate")
  else:
    p.removeClass(":indeterminate")

proc registerProgressBehaviours*(self: Progress) =
  self.behaviours.register("pos", proc(c: ComponentRoot): Behaviour =
    let b = ProgressPosBehaviour(); b.initBehaviour(c); b
  )
  self.behaviours.register("indeterminate", proc(c: ComponentRoot): Behaviour =
    let b = ProgressIndeterminateBehaviour(); b.initBehaviour(c); b
  , toVariant(false))

proc newProgress*(): Progress =
  result = Progress(isIndeterminate: false)
  result.initInteractiveComponent()
  result.addTypeClasses("Progress", "Range", "InteractiveComponent")
  Range(result).registerRangeBehaviours()
  result.registerProgressBehaviours()


proc pos*(self: Progress): float {.inline.} =
  self.behaviours.get("pos").toNumber()

proc `pos=`*(self: Progress, val: float) {.inline.} =
  self.behaviours.set("pos", toVariant(val))

proc indeterminate*(self: Progress): bool {.inline.} =
  self.behaviours.get("indeterminate").toBool()

proc `indeterminate=`*(self: Progress, val: bool) {.inline.} =
  self.behaviours.set("indeterminate", toVariant(val))
