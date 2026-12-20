## Scrollbar component containing directional increment, decrement, and draggable thumb buttons.

import std/options
import ../core/component
export component
import ../core/interactive_component
import ../components/button
import ../geom/point
import ../util/variant
import ../behaviours/behaviour
import ../behaviours/data_behaviour
import ../behaviours/default_behaviour
import ../events/ui_event
import ../events/scroll_event
import ../events/drag_event
export interactive_component
export data_behaviour

type
  Scroll* = ref object of InteractiveComponent
    minVal*: float
    maxVal*: float
    pageSizeVal*: float
    posVal*: float
    increment*: float
    thumbSize*: Option[float]

proc newScroll*(): Scroll

# --- forward declarations (auto) ---
method posFromCoord*(self: Scroll, coord: Point): float {.base.}
method applyPageFromCoord*(self: Scroll, coord: Point) {.base.}
proc createScrollButton*(self: Scroll, `type`: string): Button
proc pos*(self: Scroll): float {.inline.}
proc `pos=`*(self: Scroll, val: float) {.inline.}
proc min*(self: Scroll): float {.inline.}
proc `min=`*(self: Scroll, val: float) {.inline.}
proc max*(self: Scroll): float {.inline.}
proc `max=`*(self: Scroll, val: float) {.inline.}
proc pageSize*(self: Scroll): float {.inline.}
proc `pageSize=`*(self: Scroll, val: float) {.inline.}
method posFromCoord*(self: Scroll, coord: Point): float {.base.} = 0.0
method applyPageFromCoord*(self: Scroll, coord: Point) {.base.} = discard

type
  ScrollValueBehaviour* = ref object of DataBehaviour

method set*(self: ScrollValueBehaviour, value: Variant) =
  if value == self.get(): return
  let s = Scroll(self.component)
  var v = value.toNumber()
  if v < s.minVal: v = s.minVal
  elif v > s.maxVal: v = s.maxVal
  procCall self.DataBehaviour.set(toVariant(v))
  s.posVal = v
  s.invalidateComponentLayout()

method validateData*(self: ScrollValueBehaviour) =
  let s = Scroll(self.component)
  var ev = newUIEvent(EventChange)
  ev.value = self.value
  s.dispatch(ev)
  s.dispatch(newScrollEvent(EventScroll))
  s.dispatch(newDragEvent(EventDrag))

proc createScrollButton*(self: Scroll, `type`: string): Button =
  var b = newButton()
  b.id = "scroll-" & `type` & "-button"
  b.addClass(`type`)
  b.allowFocus = false
  discard self.addComponent(b)
  b

proc registerScrollBehaviours*(self: Scroll) =
  self.behaviours.register("pos", proc(c: ComponentRoot): Behaviour =
    let b = ScrollValueBehaviour(); b.initBehaviour(c); b
  , toVariant(0.0))

proc newScroll*(): Scroll =
  result = Scroll(
    minVal: 0.0,
    maxVal: 100.0,
    pageSizeVal: 0.0,
    posVal: 0.0,
    increment: 20.0,
    thumbSize: none(float)
  )
  result.initInteractiveComponent()
  result.addTypeClasses("Scroll", "InteractiveComponent")
  result.registerScrollBehaviours()

  discard result.createScrollButton("deinc")
  discard result.createScrollButton("thumb")
  discard result.createScrollButton("inc")


proc pos*(self: Scroll): float {.inline.} = self.posVal
proc `pos=`*(self: Scroll, val: float) {.inline.} = self.behaviours.set("pos", toVariant(val))

proc min*(self: Scroll): float {.inline.} = self.minVal
proc `min=`*(self: Scroll, val: float) {.inline.} = self.minVal = val; self.invalidateComponentLayout()

proc max*(self: Scroll): float {.inline.} = self.maxVal
proc `max=`*(self: Scroll, val: float) {.inline.} = self.maxVal = val; self.invalidateComponentLayout()

proc pageSize*(self: Scroll): float {.inline.} = self.pageSizeVal
proc `pageSize=`*(self: Scroll, val: float) {.inline.} = self.pageSizeVal = val; self.invalidateComponentLayout()
