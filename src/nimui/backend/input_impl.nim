## Mouse / keyboard dispatch: port of the per-component handlers in kha ComponentImpl
## (__onMouseMove / __onMouseDown / __onMouseUp / __onDoubleClick / __onMouseWheel / __onKey*)
## plus the Screen-level events of kha ScreenImpl. Driven centrally by the SDL event loop.

import std/[options, times, math, sequtils]
import ../core/component
import ../core/screen
import ../events/mouse_event
import ../events/keyboard_event
import ../events/ui_event
import ../events/event_type
import ../geom/rectangle
import ./text_field
import ./text_input_hooks

const
  mouseLeft* = 0
  mouseRight* = 1
  mouseMiddle* = 2

var
  setCursorHook*: proc(name: string) {.closure.} = nil
  lockCursorHook*: proc() {.closure.} = nil
  leftButtonDown* = false
  ctrlDown*, shiftDown*, altDown*: bool

proc nowStamp(): float = epochTime()

proc setCursor(name: string) =
  if not setCursorHook.isNil: setCursorHook(name)

proc findRootComponent(c: Component): Component =
  result = c
  while not result.parentComponent.isNil: result = result.parentComponent

proc findClipComponent(c: Component): Component =
  var cur = c
  while not cur.isNil:
    if not cur.componentClipRect.isNil: return cur
    cur = cur.parentComponent
  nil

proc screenXY(c: Component): (float, float) =
  var xpos = 0.0
  var ypos = 0.0
  var cur = c
  while not cur.isNil:
    xpos += cur.left; ypos += cur.top
    if not cur.componentClipRect.isNil:
      xpos -= cur.componentClipRect.left
      ypos -= cur.componentClipRect.top
    cur = cur.parentComponent
  (xpos, ypos)

proc inBounds*(c: Component, x, y: float): bool =
  if c.hidden: return false
  if screen.instance().rootComponents.find(findRootComponent(c)) == -1: return false
  let (sx, sy) = c.screenXY()
  if x >= sx and y >= sy and x <= sx + c.componentWidth() and y <= sy + c.componentHeight():
    result = true
  if result:
    let clip = findClipComponent(c)
    if not clip.isNil:
      result = false
      let (cxs, cys) = clip.screenXY()
      let sx2 = cxs + clip.componentClipRect.left
      let sy2 = cys + clip.componentClipRect.top
      if x >= sx2 and y >= sy2 and x <= sx2 + clip.componentClipRect.width and y <= sy2 + clip.componentClipRect.height:
        result = true

proc findChildrenAtPoint(c: Component, x, y: float, arr: var seq[Component]) =
  if c.inBounds(x, y):
    arr.add c
    for ch in c.childComponents: findChildrenAtPoint(ch, x, y, arr)

proc componentsAtPoint*(x, y: float): seq[Component] =
  for r in screen.instance().rootComponents: findChildrenAtPoint(r, x, y, result)

proc hasChildRecursive(parent, child: Component): bool =
  if parent == child: return true
  for t in parent.childComponents:
    if t == child or hasChildRecursive(t, child): return true
  false

proc hasComponentOver(refc: Component, x, y: float): bool =
  let arr = componentsAtPoint(x, y)
  if arr.len == 0: return false
  not hasChildRecursive(refc, arr[^1])

proc walkAll(fn: proc(c: Component)) =
  proc walk(c: Component, fn: proc(c: Component)) =
    fn(c)
    for ch in c.childComponents.toSeq: walk(ch, fn)
  for r in screen.instance().rootComponents.toSeq: walk(r, fn)

proc mkMouse(t: EventType[MouseEvent], x, y: float): MouseEvent =
  result = newMouseEvent(t)
  result.screenX = x
  result.screenY = y
  result.buttonDown = leftButtonDown
  result.ctrlKey = ctrlDown
  result.shiftKey = shiftDown

proc fire(c: Component, t: EventType[MouseEvent], x, y: float) =
  if c.hasEvent(t): c.dispatch(mkMouse(t, x, y))

proc wantsMove(c: Component): bool =
  c.hasEvent(EventMouseMove) or c.hasEvent(EventMouseOver) or c.hasEvent(EventMouseOut) or
  c.hasEvent(EventMouseWheel) or (not c.style.isNil and c.style.cursor.isSome)

proc onMouseMoveFor(c: Component, x, y: float) =
  c.lastMouseX = x; c.lastMouseY = y
  let i = c.inBounds(x, y)
  if i:
    if hasComponentOver(c, x, y):
      c.fire(EventMouseOut, x, y)
      return
    if not c.style.isNil and c.style.cursor.isSome: setCursor(c.style.cursor.get())
    c.fire(EventMouseMove, x, y)
  if i and not c.mouseOverFlag:
    if hasComponentOver(c, x, y): return
    c.mouseOverFlag = true
    c.fire(EventMouseOver, x, y)
  elif not i and c.mouseOverFlag:
    c.mouseOverFlag = false
    setCursor("default")
    c.fire(EventMouseOut, x, y)

proc handleMouseMove*(x, y: float) =
  let scr = screen.instance()
  scr.dispatch(mkMouse(EventMouseMove, x, y))
  walkAll(proc(c: Component) =
    if c.wantsMove(): onMouseMoveFor(c, x, y))
  textFieldMouseMove(x, y)

proc wantsDown(c: Component): bool =
  c.hasEvent(EventMouseDown) or c.hasEvent(EventClick) or c.hasEvent(EventRightMouseDown) or c.hasEvent(EventRightClick) or
  c.hasEvent(EventMiddleMouseDown) or c.hasEvent(EventMiddleClick)   # DEVIATION: middle button (kha has none)

proc wantsUp(c: Component): bool =
  c.hasEvent(EventMouseUp) or c.hasEvent(EventClick) or c.hasEvent(EventRightMouseUp) or c.hasEvent(EventRightClick) or
  c.hasEvent(EventMouseDown) or c.hasEvent(EventRightMouseDown) or
  c.hasEvent(EventMiddleMouseUp) or c.hasEvent(EventMiddleClick) or c.hasEvent(EventMiddleMouseDown)   # Kha maps MOUSE_DOWN -> down+up handlers

proc downEvent(button: int): EventType[MouseEvent] =
  if button == mouseLeft: EventMouseDown elif button == mouseMiddle: EventMiddleMouseDown else: EventRightMouseDown
proc upEvent(button: int): EventType[MouseEvent] =
  if button == mouseLeft: EventMouseUp elif button == mouseMiddle: EventMiddleMouseUp else: EventRightMouseUp

proc onMouseDownFor(c: Component, button: int, x, y: float) =
  c.lastMouseX = x; c.lastMouseY = y
  if c.inBounds(x, y) and not c.mouseDownFlag:
    if hasComponentOver(c, x, y): return
    c.mouseDownFlag = true
    if not c.style.isNil and c.style.cursor.isSome and c.style.cursor.get() in ["row-resize", "col-resize"]:
      if not lockCursorHook.isNil: lockCursorHook()
    c.fire(downEvent(button), x, y)

proc onMouseUpFor(c: Component, button: int, x, y: float) =
  c.lastMouseX = x; c.lastMouseY = y
  if c.inBounds(x, y):
    if hasComponentOver(c, x, y): return
    if c.mouseDownFlag:
      let isLeft = button == mouseLeft
      c.fire(if isLeft: EventClick elif button == mouseMiddle: EventMiddleClick else: EventRightClick, x, y)
      if isLeft:
        let t = nowStamp()
        c.lastClickTimeDiff = t - c.lastClickTime
        c.lastClickTime = t
        if c.lastClickTimeDiff >= 0.5:
          c.lastClickX = x; c.lastClickY = y
    c.mouseDownFlag = false
    c.fire(upEvent(button), x, y)
  c.mouseDownFlag = false

proc onDoubleClickFor(c: Component, button: int, x, y: float) =
  c.lastMouseX = x; c.lastMouseY = y
  if c.inBounds(x, y) and button == mouseLeft:
    if hasComponentOver(c, x, y): return
    c.mouseDownFlag = false
    let dist = sqrt((x - c.lastClickX) * (x - c.lastClickX) + (y - c.lastClickY) * (y - c.lastClickY))
    if c.lastClickTimeDiff < 0.5 and dist < 5:
      c.fire(EventDblClick, x, y)
  c.mouseDownFlag = false

proc handleMouseButton*(down: bool, button: int, x, y: float) =
  ## button: 0 left, 1 right, 2 middle (Kha numbering)
  let scr = screen.instance()
  if button == mouseLeft: leftButtonDown = down
  if down:
    scr.dispatch(mkMouse(downEvent(button), x, y))
    walkAll(proc(c: Component) =
      if c.wantsDown(): onMouseDownFor(c, button, x, y))
    if button == mouseLeft:
      # Only route the click to text-field editing when the topmost component under the
      # pointer is (inside) a text input. Otherwise clicking a popup menu or modal that
      # overlaps a focused editor resets its caret/selection before the menu action runs.
      let hits = componentsAtPoint(x, y)
      var top = if hits.len > 0: hits[^1] else: nil
      var overText = false
      while not top.isNil:
        if top.hasTextInput(): overText = true; break
        top = top.parentComponent
      if overText: textFieldMouseDown(x, y)
  else:
    scr.dispatch(mkMouse(upEvent(button), x, y))
    walkAll(proc(c: Component) =
      if c.wantsUp(): onMouseUpFor(c, button, x, y))
    walkAll(proc(c: Component) =
      if c.hasEvent(EventDblClick): onDoubleClickFor(c, button, x, y))
    if button == mouseLeft: textFieldMouseUp()

proc handleMouseWheel*(delta: float, x, y: float) =
  ## delta: positive = wheel up (SDL); Kha passes -delta clamped to [-1,1]
  let d = max(-1.0, min(1.0, -delta))
  let scr = screen.instance()
  let ev = mkMouse(EventMouseWheel, x, y)
  ev.delta = d
  scr.dispatch(ev)
  walkAll(proc(c: Component) =
    if c.hasEvent(EventMouseWheel) and c.inBounds(c.lastMouseX, c.lastMouseY):
      let e = mkMouse(EventMouseWheel, c.lastMouseX, c.lastMouseY)
      e.delta = d
      c.dispatch(e))

proc mkKey(t: EventType[KeyboardEvent], code: int): KeyboardEvent =
  result = newKeyboardEvent(t)
  result.keyCode = code
  result.ctrlKey = ctrlDown
  result.shiftKey = shiftDown
  result.altKey = altDown

proc handleKey*(down: bool, code: int) =
  let t = if down: EventKeyDown else: EventKeyUp
  screen.instance().dispatch(mkKey(t, code))
  if down: textFieldKeyDown(code, shiftDown, ctrlDown) else: textFieldKeyUp(code)
  walkAll(proc(c: Component) =
    if c.hasEvent(t) and c.hasClass(":active"):
      c.dispatch(mkKey(t, code)))


handleTextInputProc = textFieldTextInput
