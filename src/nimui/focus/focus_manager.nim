## Keyboard navigation and focus tracking across visual views and trees.

import std/tables
import ../core/component
export component
import ../core/screen
import ../backend/screen_base
import ../events/mouse_event
import ./focus_applicator

type
  FocusManager* = ref object
    autoFocus*: bool
    enabled*: bool
    applicators: seq[FocusApplicator]
    lastFocuses: Table[Component, Component]
    currentFocus: Component

var gFocusManagerInstance: FocusManager = nil
var onUnfocus*: proc(c: Component) {.closure.} = nil   ## set by InteractiveComponent: old.focus = false

proc instance*(): FocusManager =
  if gFocusManagerInstance.isNil:
    gFocusManagerInstance = FocusManager(
      autoFocus: true,
      enabled: true,
      applicators: @[FocusApplicator(newStyleFocusApplicator())],
      lastFocuses: initTable[Component, Component](),
      currentFocus: nil
    )
    # Listen to root mouse presses to automatically clear or reposition focus
    screen.instance().registerEvent(EventMouseDown, proc(e: MouseEvent) =
      let under = screen.instance().findComponentsUnderPoint(e.screenX, e.screenY)
      if under.len == 0:
        gFocusManagerInstance.currentFocus = nil
    )
  gFocusManagerInstance

proc applyFocus(self: FocusManager, c: Component) =
  if c.isNil: return
  for a in self.applicators:
    if a.enabled: a.apply(c)

proc unapplyFocus(self: FocusManager, c: Component) =
  if c.isNil: return
  for a in self.applicators:
    if a.enabled: a.unapply(c)

proc focus*(self: FocusManager): Component {.inline.} =
  if not self.currentFocus.isNil and self.currentFocus.isDisposed:
    self.currentFocus = nil
  self.currentFocus

proc `focus=`*(self: FocusManager, value: Component) =
  if not self.enabled or self.currentFocus == value:
    return

  let old = self.currentFocus
  if not old.isNil and not old.isDisposed:
    self.unapplyFocus(old)

  self.currentFocus = value
  if not old.isNil and not old.isDisposed and not onUnfocus.isNil:
    onUnfocus(old)
  if not self.currentFocus.isNil:
    let root = self.currentFocus.rootComponent()
    self.lastFocuses[root] = self.currentFocus
    self.applyFocus(self.currentFocus)

proc pushView*(self: FocusManager, view: Component) =
  if self.autoFocus and not view.isNil:
    self.focus = view

proc removeView*(self: FocusManager, view: Component) =
  self.lastFocuses.del(view)
  if self.currentFocus == view:
    self.focus = nil

proc focusNext*(self: FocusManager): Component =
  let top = screen.instance().topComponent()
  if top.isNil: return nil
  var list: seq[Component] = @[]
  top.walkComponents(proc(c: Component): bool =
    if not c.hidden and not c.disabled:
      list.add(c)
    true
  )
  if list.len == 0: return nil
  let curIdx = list.find(self.currentFocus)
  let nextIdx = if curIdx == -1 or curIdx >= list.len - 1: 0 else: curIdx + 1
  self.focus = list[nextIdx]
  self.focus

proc focusPrev*(self: FocusManager): Component =
  let top = screen.instance().topComponent()
  if top.isNil: return nil
  var list: seq[Component] = @[]
  top.walkComponents(proc(c: Component): bool =
    if not c.hidden and not c.disabled:
      list.add(c)
    true
  )
  if list.len == 0: return nil
  let curIdx = list.find(self.currentFocus)
  let prevIdx = if curIdx <= 0: list.len - 1 else: curIdx - 1
  self.focus = list[prevIdx]
  self.focus

proc setInstance*(m: FocusManager) = gFocusManagerInstance = m
