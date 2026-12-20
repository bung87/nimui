## Range slider component supporting single and double-thumb values, steps, and tick marks.

import std/[options, math]
import ../core/component
export component
import ../core/interactive_component
import ../core/composite_builder
import ../components/button
import ../geom/point
import ../util/variant
import ../util/math_util
import ../behaviours/behaviour
import ../behaviours/data_behaviour
import ../behaviours/default_behaviour
import ../events/ui_event
import ../events/drag_event
import ../events/action_event
import ../actions/action_type
import ../events/mouse_event
import ../core/screen
import ./range
export interactive_component
export data_behaviour

type
  Slider* = ref object of InteractiveComponent
    minVal*: float
    maxVal*: float
    precision*: Option[int]
    startVal*: Option[float]
    endVal*: float
    centerVal*: Option[float]
    stepVal*: Option[float]
    minorTicksVal*: Option[float]
    majorTicksVal*: Option[float]
    activeThumb*: Button
    dragOffset*: Point
    screenMoveFn*, screenUpFn*: proc(e: MouseEvent) {.closure.}
    dragWired*: bool
    repeats*: int
    rangeSynced*: bool
    thumbDownFn*, rangeDownFn*: proc(e: MouseEvent) {.closure.}
    actionStartFn*, actionEndFn*: proc(e: ActionEvent) {.closure.}

  SliderBuilder* = ref object of CompositeBuilder

proc newSlider*(): Slider

# --- forward declarations (auto) ---
method posFromCoord*(self: Slider, coord: Point): float {.base.}
proc createThumb*(self: Slider, id: string): Button
proc pos*(self: Slider): float {.inline.}
proc `pos=`*(self: Slider, val: float) {.inline.}
proc min*(self: Slider): float {.inline.}
proc `min=`*(self: Slider, val: float) {.inline.}
proc max*(self: Slider): float {.inline.}
proc `max=`*(self: Slider, val: float) {.inline.}
method posFromCoord*(self: Slider, coord: Point): float {.base.} =
  let r = findComponent[Range](self, "")
  if not r.isNil: r.posFromCoord(coord) else: 0.0

proc createThumb*(self: Slider, id: string): Button =
  var b = findComponent[Button](self, id)
  if b.isNil:
    b = newButton()
    b.id = id
    b.addClass(id)
    b.allowFocus = false
    b.remainPressed = true
    discard self.addComponent(b)
  b

type
  SliderEndBehaviour* = ref object of DataBehaviour

proc applyStepPrecision(s: Slider, v: float): float =
  result = v
  if s.precision.isSome: result = round(result, s.precision.get())
  if s.stepVal.isSome: result = roundToNearest(result, s.stepVal.get())

proc clampToRange(s: Slider, v: float): float =
  result = v
  if result < s.minVal: result = s.minVal
  elif result > s.maxVal: result = s.maxVal

proc dispatchSliderChange(s: Slider, prev, value: Variant) =
  ## Haxe forwards Range CHANGE as Slider CHANGE (+ DRAG while a thumb is held)
  var ev = newUIEvent(EventChange)
  ev.previousValue = prev
  ev.value = value
  s.dispatch(ev)
  if not s.activeThumb.isNil:
    var d = newDragEvent(EventDrag)
    d.previousValue = prev
    d.value = value
    s.dispatch(d)

method validateData*(self: SliderEndBehaviour) =
  let s = Slider(self.component)
  if self.value.isNull: return
  var v = self.value.toNumber()
  if v != v: return                      # NaN
  let prev = toVariant(s.endVal)
  v = s.applyStepPrecision(s.clampToRange(v))
  let r = findComponent[Range](s, "")
  if not r.isNil:
    if s.centerVal.isSome:
      let c = s.centerVal.get()
      if v >= c:
        r.virtualStart = some(c); r.virtualEnd = some(v)
      else:
        r.virtualStart = some(v); r.virtualEnd = some(c)
    r.end = v
  s.endVal = v
  self.value = toVariant(v)               # Haxe writes the clamped/stepped value back
  s.invalidateComponentLayout()
  if prev.toNumber() != v or not s.rangeSynced:
    s.rangeSynced = true
    s.dispatchSliderChange(prev, toVariant(v))

proc registerSliderBehaviours*(self: Slider) =
  self.behaviours.register("end", proc(c: ComponentRoot): Behaviour =
    let b = SliderEndBehaviour(); b.initBehaviour(c); b
  , toVariant(0.0))

proc wireSliderEvents(self: Slider)

proc updateTicks(self: Slider, kind: string, v: Option[float]) =
  ## Haxe MinorTicks / MajorTicks behaviours: tick components are children right after the range
  let cls = kind & "-ticks"
  let tickCls = kind & "-tick"
  if v.isNone or v.get() <= 0.0 or v.get() != v.get():
    self.removeClass(cls)
    return
  self.addClass(cls)
  var ticks: seq[Component]
  for c in self.childComponents:
    if c.hasClass(tickCls): ticks.add c
  let n = int((self.maxVal - self.minVal) / v.get()) + 1
  if ticks.len != n:
    let rng = findComponent[Range](self, "")
    let index = self.getComponentIndex(rng)
    for _ in 0 ..< max(0, n - ticks.len):
      let tick = newComponent()
      tick.addClass(tickCls)
      discard self.addComponent(tick)
      self.setComponentIndex(tick, index + 1)
    for _ in 0 ..< max(0, ticks.len - n):
      discard self.removeComponentAt(index + 1)
  self.invalidateComponentLayout()

proc minorTicks*(self: Slider): Option[float] {.inline.} = self.minorTicksVal
proc `minorTicks=`*(self: Slider, v: float) =
  self.minorTicksVal = some(v); self.updateTicks("minor", self.minorTicksVal)
proc majorTicks*(self: Slider): Option[float] {.inline.} = self.majorTicksVal
proc `majorTicks=`*(self: Slider, v: float) =
  self.majorTicksVal = some(v); self.updateTicks("major", self.majorTicksVal)

proc newSlider*(): Slider =
  result = Slider(
    minVal: 0.0,
    maxVal: 100.0,
    precision: none(int),
    startVal: none(float),
    endVal: 0.0,
    centerVal: none(float),
    stepVal: none(float),
    minorTicksVal: none(float),
    majorTicksVal: none(float)
  )
  result.initInteractiveComponent()
  result.addTypeClasses("Slider", "InteractiveComponent")
  result.registerSliderBehaviours()


  discard result.createThumb("end-thumb")

proc pos*(self: Slider): float =
  ## Haxe PosBehaviour.get: the value that was just set is returned immediately (before validation)
  let v = self.behaviours.get("end")
  if v.isNull: self.endVal else: v.toNumber()
proc `pos=`*(self: Slider, val: float) {.inline.} = self.behaviours.set("end", toVariant(val))

proc `end`*(self: Slider): float {.inline.} = self.endVal
proc `end=`*(self: Slider, val: float) {.inline.} = self.pos = val
proc value*(self: Slider): float = self.pos
proc `value=`*(self: Slider, val: float) {.inline.} = self.pos = val

proc min*(self: Slider): float {.inline.} = self.minVal
proc `min=`*(self: Slider, val: float) {.inline.} =
  ## Haxe MinBehaviour
  self.minVal = val
  let r = findComponent[Range](self, "")
  if not r.isNil:
    if self.startVal.isNone: r.start = val
    r.min = val
  if self.minorTicksVal.isSome: self.updateTicks("minor", self.minorTicksVal)
  if self.majorTicksVal.isSome: self.updateTicks("major", self.majorTicksVal)
  self.invalidateComponentLayout()

proc max*(self: Slider): float {.inline.} = self.maxVal
proc `max=`*(self: Slider, val: float) {.inline.} =
  self.maxVal = val
  let r = findComponent[Range](self, "")
  if not r.isNil: r.max = val
  if self.minorTicksVal.isSome: self.updateTicks("minor", self.minorTicksVal)
  if self.majorTicksVal.isSome: self.updateTicks("major", self.majorTicksVal)
  self.invalidateComponentLayout()

proc step*(self: Slider): Option[float] {.inline.} = self.stepVal
proc `step=`*(self: Slider, v: float) = self.stepVal = some(v)
proc `precision=`*(self: Slider, v: int) = self.precision = some(v)

proc start*(self: Slider): Option[float] {.inline.} = self.startVal
proc `start=`*(self: Slider, val: float) =
  ## Haxe StartBehaviour: creates the second thumb on demand (two-thumb range slider)
  if val != val: return
  let created = self.findComponent[:Button]("start-thumb").isNil
  discard self.createThumb("start-thumb")
  if created: self.wireSliderEvents()
  let prev = toVariant(self.startVal.get(self.minVal))
  let v = self.applyStepPrecision(self.clampToRange(val))
  self.startVal = some(v)
  let r = findComponent[Range](self, "")
  if not r.isNil: r.start = v
  self.invalidateComponentLayout()
  self.dispatchSliderChange(prev, toVariant(v))

proc center*(self: Slider): Option[float] {.inline.} = self.centerVal
proc `center=`*(self: Slider, val: float) =
  ## Haxe CenterBehaviour: bar is drawn from the centre value to the thumb
  self.centerVal = some(val)
  self.pos = val
  let r = findComponent[Range](self, "")
  if not r.isNil: r.virtualStart = some(val)
  self.addClass("with-center")

proc clearCenter*(self: Slider) =
  self.centerVal = none(float)
  let r = findComponent[Range](self, "")
  if not r.isNil: r.virtualStart = none(float); r.virtualEnd = none(float)
  self.removeClass("with-center")


# ---- mouse interaction (port of SliderBuilder thumb/track handling) -----------------
proc startDrag(self: Slider, thumb: Button, offX, offY: float) =
  self.dragOffset = newPoint(offX, offY)
  self.activeThumb = thumb
  screen.instance().registerEvent(EventMouseMove, self.screenMoveFn)
  screen.instance().registerEvent(EventMouseUp, self.screenUpFn)
  self.dispatch(newDragEvent(EventDragStart))

proc stopDrag(self: Slider) =
  self.activeThumb = nil
  screen.instance().unregisterEvent(EventMouseUp, self.screenUpFn)
  screen.instance().unregisterEvent(EventMouseMove, self.screenMoveFn)
  self.dispatch(newDragEvent(EventDragEnd))

proc wireSliderEvents(self: Slider) =
  ## Haxe SliderBuilder.Events.register (idempotent)
  let selfRef = self
  if self.thumbDownFn.isNil:
    self.thumbDownFn = proc(e: MouseEvent) =
      e.cancel()
      selfRef.focus = true
      selfRef.startDrag(Button(e.target), e.localX(), e.localY())
    self.screenUpFn = proc(e: MouseEvent) = selfRef.stopDrag()
    self.screenMoveFn = proc(e: MouseEvent) =
      let th = selfRef.activeThumb
      if th.isNil: return
      var coord = newPoint()
      coord.x = (e.screenX - selfRef.screenLeft() - selfRef.dragOffset.x) - selfRef.paddingLeft() + th.width() / 2
      coord.y = (e.screenY - selfRef.screenTop() - selfRef.dragOffset.y) - selfRef.paddingTop() + th.height() / 2
      let rg = findComponent[Range](selfRef, "range")
      let pos = if rg.isNil: 0.0 else: rg.posFromCoord(coord)
      # DEVIATION: Haxe subtracts builder.getStartOffset() because its posFromCoord adds range.start;
      # Nim's posFromCoord is absolute, so no offset is needed (and min != 0 works).
      if th.id == "start-thumb":
        selfRef.start = min(pos, selfRef.endVal)
      else:
        selfRef.pos = pos
    self.rangeDownFn = proc(e: MouseEvent) =
      let endThumb = findComponent[Button](selfRef, "end-thumb")
      let startThumb = findComponent[Button](selfRef, "start-thumb")
      if not startThumb.isNil and startThumb.hitTest(e.screenX, e.screenY): return
      if not endThumb.isNil and endThumb.hitTest(e.screenX, e.screenY): return
      selfRef.focus = true
      e.cancel()
      var coord = newPoint()
      coord.x = (e.screenX - selfRef.screenLeft()) - selfRef.paddingLeft()
      coord.y = (e.screenY - selfRef.screenTop()) - selfRef.paddingTop()
      let rg = findComponent[Range](selfRef, "range")
      let pos = rg.posFromCoord(coord)
      if startThumb.isNil:
        selfRef.pos = pos
        selfRef.startDrag(endThumb, endThumb.width() / 2, endThumb.height() / 2)
        return
      let d1 = selfRef.endVal - selfRef.startVal.get(selfRef.minVal)
      let d2 = pos - selfRef.startVal.get(selfRef.minVal)
      if d2 < d1 / 2:
        selfRef.start = pos
        selfRef.startDrag(startThumb, startThumb.width() / 2, startThumb.height() / 2)
      else:
        selfRef.pos = pos
        selfRef.startDrag(endThumb, endThumb.width() / 2, endThumb.height() / 2)
    self.actionStartFn = proc(e: ActionEvent) =
      var diff = 1.0
      case e.action
      of ActionType.Right, ActionType.Up: discard
      of ActionType.Left, ActionType.Down: diff = -1.0
      else: return
      inc selfRef.repeats
      e.repeater = true
      let step = selfRef.stepVal.get(1.0)
      var speed = step * float(selfRef.repeats * selfRef.repeats * selfRef.repeats)
      let maxSpeed = roundToNearest((selfRef.maxVal - selfRef.minVal) / 6.0, step)
      if speed > maxSpeed: speed = maxSpeed
      var nv = selfRef.value + diff * speed
      if selfRef.stepVal.isNone: nv = math.round(nv)
      selfRef.value = nv
    self.actionEndFn = proc(e: ActionEvent) =
      case e.action
      of ActionType.Right, ActionType.Up, ActionType.Left, ActionType.Down: selfRef.repeats = 0
      else: discard
  for th in [findComponent[Button](self, "end-thumb"), findComponent[Button](self, "start-thumb")]:
    if not th.isNil and not th.hasEvent(EventMouseDown, self.thumbDownFn):
      th.registerEvent(EventMouseDown, self.thumbDownFn)
  let rng = findComponent[Range](self, "range")
  if not rng.isNil and not rng.hasEvent(EventMouseDown, self.rangeDownFn):
    rng.registerEvent(EventMouseDown, self.rangeDownFn)
  if not self.hasEvent(EventActionStart, self.actionStartFn):
    self.registerEvent(EventActionStart, self.actionStartFn)
  if not self.hasEvent(EventActionEnd, self.actionEndFn):
    self.registerEvent(EventActionEnd, self.actionEndFn)

method onReady*(self: Slider) =
  self.dragWired = true
  self.wireSliderEvents()
