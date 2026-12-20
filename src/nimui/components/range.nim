## Range bar component displaying a filled interval from min to max.

import std/[options, math]
import ../core/component
export component
import ../core/interactive_component
import ../core/composite_builder
import ../core/screen
import ../geom/point
import ../util/variant
import ../util/math_util
import ../behaviours/behaviour
import ../behaviours/data_behaviour
import ../behaviours/default_behaviour
import ../behaviours/invalidating_behaviour
import ../events/ui_event
import ../events/mouse_event
export interactive_component
export data_behaviour

type
  Range* = ref object of InteractiveComponent
    minVal*: float
    maxVal*: float
    startVal*: Option[float]
    endVal*: float
    precision*: int
    step*: float
    allowInteractionVal*: bool
    virtualStart*: Option[float]
    virtualEnd*: Option[float]

  RangeBuilder* = ref object of CompositeBuilder

proc newRange*(): Range

# --- forward declarations (auto) ---
method posFromCoord*(self: Range, coord: Point): float {.base.}
proc applyPos*(self: Range, rawPos: float)
proc min*(self: Range): float {.inline.}
proc `min=`*(self: Range, val: float) {.inline.}
proc max*(self: Range): float {.inline.}
proc `max=`*(self: Range, val: float) {.inline.}
proc start*(self: Range): Option[float] {.inline.}
proc `start=`*(self: Range, val: float) {.inline.}
proc `end`*(self: Range): float {.inline.}
proc `end=`*(self: Range, val: float) {.inline.}
method posFromCoord*(self: Range, coord: Point): float {.base.} = 0.0

# Behaviours
type
  RangeMinBehaviour* = ref object of DataBehaviour

method validateData*(self: RangeMinBehaviour) =
  let r = Range(self.component)
  r.minVal = self.value.toNumber()
  if r.startVal.isSome and r.startVal.get() < r.minVal:
    r.startVal = some(r.minVal)
  r.invalidateComponentLayout()

type
  RangeMaxBehaviour* = ref object of DataBehaviour

method validateData*(self: RangeMaxBehaviour) =
  let r = Range(self.component)
  r.maxVal = self.value.toNumber()
  if r.endVal > r.maxVal:
    r.endVal = r.maxVal
  r.invalidateComponentLayout()

type
  RangeStartBehaviour* = ref object of DataBehaviour

method validateData*(self: RangeStartBehaviour) =
  let r = Range(self.component)
  if not self.value.isNull:
    var v = self.value.toNumber()
    if v < r.minVal: v = r.minVal
    elif v > r.maxVal: v = r.maxVal
    r.startVal = some(v)
  else:
    r.startVal = none(float)
  r.invalidateComponentLayout()

  var ev = newUIEvent(EventChange)
  ev.previousValue = self.previousValue
  ev.value = self.value
  r.dispatch(ev)

type
  RangeEndBehaviour* = ref object of DataBehaviour

method validateData*(self: RangeEndBehaviour) =
  let r = Range(self.component)
  var v = self.value.toNumber()
  if v < r.minVal: v = r.minVal
  elif v > r.maxVal: v = r.maxVal
  r.endVal = v
  r.invalidateComponentLayout()

  var ev = newUIEvent(EventChange)
  ev.previousValue = self.previousValue
  ev.value = self.value
  r.dispatch(ev)

proc applyPos*(self: Range, rawPos: float) =
  var pos = round(rawPos, self.precision)
  if self.step > 0:
    pos = ceil(pos / self.step) * self.step

  let curStart = self.startVal.get(self.minVal)
  let d1 = self.endVal - curStart
  let d2 = pos - curStart

  if d2 < d1 / 2.0:
    self.behaviours.set("start", toVariant(pos))
  else:
    self.behaviours.set("end", toVariant(pos))

proc findRangeValue*(r: Component): Component =
  ## the filled part: `range-value` (ranges/sliders) or `progress-value` (progress bars)
  result = findComponent[Component](r, "range-value")
  if result.isNil: result = findComponent[Component](r, "progress-value")

proc registerRangeBehaviours*(self: Range) =
  self.behaviours.register("min", proc(c: ComponentRoot): Behaviour =
    let b = RangeMinBehaviour(); b.initBehaviour(c); b
  , toVariant(0.0))
  self.behaviours.register("max", proc(c: ComponentRoot): Behaviour =
    let b = RangeMaxBehaviour(); b.initBehaviour(c); b
  , toVariant(100.0))
  self.behaviours.register("start", proc(c: ComponentRoot): Behaviour =
    let b = RangeStartBehaviour(); b.initBehaviour(c); b
  )
  self.behaviours.register("end", proc(c: ComponentRoot): Behaviour =
    let b = RangeEndBehaviour(); b.initBehaviour(c); b
  , toVariant(0.0))
  # CSS keyframes (e.g. progress `indeterminate`) animate `start`/`end` by name (Haxe: Reflect on the component)
  let selfRef = self
  self.animGet = proc(name: string): Option[float] =
    case name
    of "start": some(selfRef.start.get(selfRef.min))
    of "end": some(selfRef.`end`)
    else: none(float)
  self.animSet = proc(name: string, v: float): bool =
    case name
    of "start": selfRef.start = v; true
    of "end": selfRef.`end` = v; true
    else: false

proc newRange*(): Range =
  result = Range(
    minVal: 0.0,
    maxVal: 100.0,
    startVal: none(float),
    endVal: 0.0,
    precision: 0,
    step: 0.0,
    allowInteractionVal: false,
    virtualStart: none(float),
    virtualEnd: none(float)
  )
  result.initInteractiveComponent()
  result.addTypeClasses("Range", "InteractiveComponent")
  result.registerRangeBehaviours()





  let valComp = newComponent()
  valComp.id = "range-value"
  valComp.addClass("range-value")
  discard result.addComponent(valComp)

proc min*(self: Range): float {.inline.} = self.behaviours.get("min").toNumber()
proc `min=`*(self: Range, val: float) {.inline.} = self.behaviours.set("min", toVariant(val))

proc max*(self: Range): float {.inline.} = self.behaviours.get("max").toNumber()
proc `max=`*(self: Range, val: float) {.inline.} = self.behaviours.set("max", toVariant(val))

proc start*(self: Range): Option[float] {.inline.} = self.startVal
proc `start=`*(self: Range, val: float) {.inline.} = self.behaviours.set("start", toVariant(val))

proc `end`*(self: Range): float {.inline.} = self.behaviours.get("end").toNumber()
proc `end=`*(self: Range, val: float) {.inline.} = self.behaviours.set("end", toVariant(val))
