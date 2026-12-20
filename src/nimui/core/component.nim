## Complete Component implementation providing CSS styling, child querying, animations, and layouts.

import std/[options, tables, strutils]
import ../geom/size as geomSize
import ../geom/rectangle
import ../util/variant
import ../util/string_util
import ../util/timer
import ../call_later
import ../validation/invalidation_flags
import ../validation/validation_manager
import ../styles/style
import ../styles/parser
import ../styles/style_applier
import ../styles/elements/directive
import ../styles/elements/animation_key_frames
import ../styles/animation/animation
import ../events/ui_event
import ../events/mouse_event
import ../events/keyboard_event
import ../events/animation_event
import ../events/animation_event
import ../events/event_type
import ../backend/component_base
export component_base
export keyboard_event, mouse_event, animation_event
import ./composite_builder
import ../layouts/layout as layoutMod
import ../layouts/default_layout
import ./toolkit_bridge
import ./style_props
export style_props
import ./text_display
import ./text_input
import ./image_display
import ../backend/text_display_impl
import ../backend/image_display_impl
export text_display, text_input, image_display
import ../behaviours/behaviours
export behaviours
import ../styles/composite_style_sheet
import ../styles/style_sheet

# Forward Declarations
proc validateComponentAutoSize(self: Component): bool
proc enforceSizeConstraints(self: Component)
proc assignPositionClasses(self: Component, invalidate: bool = true)
proc createLayout(self: Component): Layout
proc walkComponents*(self: Component, callback: proc(c: Component): bool {.closure.})
method applyStyle*(self: Component, s: Style)
method onReady*(self: Component) {.base.} = discard
proc disposeComponent*(self: Component)
proc layout*(self: Component): Layout {.inline.} = self.layoutVal
proc `layout=`*(self: Component, value: Layout) =
  ## Haxe set_layout: wires layout.component and re-lays out
  if self.layoutVal == value: return
  if not self.layoutVal.isNil: self.layoutVal.component = nil
  self.layoutVal = value
  if not value.isNil:
    value.component = self
    self.invalidateComponentLayout()

proc ready*(self: Component)

# Event handler properties: assigning registers (and replaces) the listener, as in Haxe
proc setHandler[T: UIEvent](self: Component, ev: EventType[T], field: var proc(e: T) {.closure.}, fn: proc(e: T) {.closure.}) =
  if not field.isNil: self.unregisterEvent(ev, field)
  field = fn
  if not fn.isNil: self.registerEvent(ev, fn)

proc onClick*(self: Component): proc(e: MouseEvent) {.closure.} = self.onClickFn
proc `onClick=`*(self: Component, fn: proc(e: MouseEvent) {.closure.}) =
  self.setHandler(EventClick, self.onClickFn, fn)

proc onMouseOver*(self: Component): proc(e: MouseEvent) {.closure.} = self.onMouseOverFn
proc `onMouseOver=`*(self: Component, fn: proc(e: MouseEvent) {.closure.}) =
  self.setHandler(EventMouseOver, self.onMouseOverFn, fn)

proc onMouseOut*(self: Component): proc(e: MouseEvent) {.closure.} = self.onMouseOutFn
proc `onMouseOut=`*(self: Component, fn: proc(e: MouseEvent) {.closure.}) =
  self.setHandler(EventMouseOut, self.onMouseOutFn, fn)

proc onDblClick*(self: Component): proc(e: MouseEvent) {.closure.} = self.onDblClickFn
proc `onDblClick=`*(self: Component, fn: proc(e: MouseEvent) {.closure.}) =
  self.setHandler(EventDblClick, self.onDblClickFn, fn)

proc onRightClick*(self: Component): proc(e: MouseEvent) {.closure.} = self.onRightClickFn
proc `onRightClick=`*(self: Component, fn: proc(e: MouseEvent) {.closure.}) =
  self.setHandler(EventRightClick, self.onRightClickFn, fn)

proc onMouseDown*(self: Component): proc(e: MouseEvent) {.closure.} = self.onMouseDownFn
proc `onMouseDown=`*(self: Component, fn: proc(e: MouseEvent) {.closure.}) =
  self.setHandler(EventMouseDown, self.onMouseDownFn, fn)

proc onMouseUp*(self: Component): proc(e: MouseEvent) {.closure.} = self.onMouseUpFn
proc `onMouseUp=`*(self: Component, fn: proc(e: MouseEvent) {.closure.}) =
  self.setHandler(EventMouseUp, self.onMouseUpFn, fn)

proc onMouseMove*(self: Component): proc(e: MouseEvent) {.closure.} = self.onMouseMoveFn
proc `onMouseMove=`*(self: Component, fn: proc(e: MouseEvent) {.closure.}) =
  self.setHandler(EventMouseMove, self.onMouseMoveFn, fn)

proc onMouseWheel*(self: Component): proc(e: MouseEvent) {.closure.} = self.onMouseWheelFn
proc `onMouseWheel=`*(self: Component, fn: proc(e: MouseEvent) {.closure.}) =
  self.setHandler(EventMouseWheel, self.onMouseWheelFn, fn)

proc onRightMouseDown*(self: Component): proc(e: MouseEvent) {.closure.} = self.onRightMouseDownFn
proc `onRightMouseDown=`*(self: Component, fn: proc(e: MouseEvent) {.closure.}) =
  self.setHandler(EventRightMouseDown, self.onRightMouseDownFn, fn)

proc onRightMouseUp*(self: Component): proc(e: MouseEvent) {.closure.} = self.onRightMouseUpFn
proc `onRightMouseUp=`*(self: Component, fn: proc(e: MouseEvent) {.closure.}) =
  self.setHandler(EventRightMouseUp, self.onRightMouseUpFn, fn)

proc onKeyDown*(self: Component): proc(e: KeyboardEvent) {.closure.} = self.onKeyDownFn
proc `onKeyDown=`*(self: Component, fn: proc(e: KeyboardEvent) {.closure.}) =
  self.setHandler(EventKeyDown, self.onKeyDownFn, fn)

proc onKeyUp*(self: Component): proc(e: KeyboardEvent) {.closure.} = self.onKeyUpFn
proc `onKeyUp=`*(self: Component, fn: proc(e: KeyboardEvent) {.closure.}) =
  self.setHandler(EventKeyUp, self.onKeyUpFn, fn)

proc onChange*(self: Component): proc(e: UIEvent) {.closure.} = self.onChangeFn
proc `onChange=`*(self: Component, fn: proc(e: UIEvent) {.closure.}) =
  self.setHandler(EventChange, self.onChangeFn, fn)

proc onAnimationStart*(self: Component): proc(e: AnimationEvent) {.closure.} = self.onAnimationStartFn
proc `onAnimationStart=`*(self: Component, fn: proc(e: AnimationEvent) {.closure.}) =
  self.setHandler(EventAnimationStart, self.onAnimationStartFn, fn)

proc onAnimationFrame*(self: Component): proc(e: AnimationEvent) {.closure.} = self.onAnimationFrameFn
proc `onAnimationFrame=`*(self: Component, fn: proc(e: AnimationEvent) {.closure.}) =
  self.setHandler(EventAnimationFrame, self.onAnimationFrameFn, fn)

proc onAnimationEnd*(self: Component): proc(e: AnimationEvent) {.closure.} = self.onAnimationEndFn
proc `onAnimationEnd=`*(self: Component, fn: proc(e: AnimationEvent) {.closure.}) =
  self.setHandler(EventAnimationEnd, self.onAnimationEndFn, fn)

proc findComponentsUnderPoint*(self: Component, screenX, screenY: float): seq[Component] =
  ## Descendants (not self) whose bounds contain the screen point, in tree order.
  var found: seq[Component] = @[]
  proc walk(c: Component) =
    for ch in c.childComponents:
      if ch.hitTest(screenX, screenY): found.add ch
      walk(ch)
  walk(self)
  found

# Text / image display objects
proc hasTextDisplay*(self: Component): bool {.inline.} = not self.textDisplay.isNil
proc hasTextInput*(self: Component): bool {.inline.} = not self.textInput.isNil
proc hasImageDisplay*(self: Component): bool {.inline.} = not self.imageDisplay.isNil

proc createTextDisplay*(self: Component, text: string = ""): TextDisplay =
  if self.textDisplay.isNil:
    self.textDisplay = newTextDisplay()
    self.textDisplay.parentComponent = self
    self.textDisplay.textStyle = self.style
    self.textDisplay.displayData.wordWrap = true
    self.invalidateComponentLayout()
  if text.len > 0: self.textDisplay.text = text
  self.textDisplay

proc getTextDisplay*(self: Component): TextDisplay =
  if self.textDisplay.isNil: discard self.createTextDisplay()
  self.textDisplay

proc createTextInput*(self: Component, text: string = ""): TextInput =
  if self.textInput.isNil:
    self.textInput = newTextInput()
    self.textInput.parentComponent = self
    self.textInput.textStyle = self.style
    self.invalidateComponentLayout()
  if text.len > 0: self.textInput.text = text
  self.textInput

proc getTextInput*(self: Component): TextInput =
  if self.textInput.isNil: discard self.createTextInput()
  self.textInput

proc createImageDisplay*(self: Component): ImageDisplay =
  if self.imageDisplay.isNil:
    self.imageDisplay = newImageDisplay()
    self.imageDisplay.parentComponent = self
    self.invalidateComponentLayout()
  self.imageDisplay

proc getImageDisplay*(self: Component): ImageDisplay =
  if self.imageDisplay.isNil: discard self.createImageDisplay()
  self.imageDisplay

proc removeImageDisplay*(self: Component) =
  if not self.imageDisplay.isNil:
    self.imageDisplay.parentComponent = nil
    self.imageDisplay = nil
    self.invalidateComponentLayout()

proc create*(self: Component) =
  if self.layout.isNil:
    self.layout = self.createLayout()

  if not self.compositeBuilderFactory.isNil and self.compositeBuilder.isNil:
    self.compositeBuilder = self.compositeBuilderFactory(self)
    self.compositeBuilder.create()

  self.behaviours.applyDefaults()

  callLater(proc() =
    var ev = newUIEvent(EventComponentCreated, bubble = true)
    ev.relatedComponent = self
    self.dispatch(ev)
  )

let noOverrides = newStyle()           # NEVER modified: the initial style of every component (it is replaced, not changed) and what customStyle is compared with

type TypeNameInfo = tuple[lower, dashed: string]   # dashed is "" when it equals lower
var typeNameCache = initTable[string, TypeNameInfo]()
proc typeNameInfo(tn: string): TypeNameInfo =
  ## lower-cased / dashed class names of a type name, computed once per type (every component construction used to redo the string work)
  result = typeNameCache.getOrDefault(tn)
  if result.lower.len == 0:
    let low = tn.toLowerAscii()
    let d = toDashes(tn)
    result = (low, if d != low: d else: "")
    typeNameCache[tn] = result

proc initComponent*(self: Component, typeNames: varargs[string]) =
  self.initComponentBase()
  self.registerComponentBehaviours()
  self.componentTabIndex = 0
  self.style = noOverrides
  self.classes = @[]
  self.hidden = false
  self.includeInLayout = true
  self.invalidateRecursivelyOnShow = true
  self.initialSizeApplied = false
  self.cascadeActive = false
  self.nodeName = "component"
  self.className = "Component"
  self.userData = newVariant()

  when defined(js):
    self.addClass("html5", invalidate = false)
  else:
    self.addClass("native", invalidate = false)
    self.addClass("sdl-pixie", invalidate = false)

  # one CSS class per level of the inheritance chain (plain and dashed), as in Haxe
  if typeNames.len > 0:
    self.className = typeNames[0]
    self.nodeName = typeNameInfo(typeNames[0]).lower
  for tn in typeNames:
    let info = typeNameInfo(tn)
    self.addClass(info.lower, invalidate = false)
    if info.dashed.len > 0: self.addClass(info.dashed, invalidate = false)
  self.addClass("component", invalidate = false)

  # Initial style evaluation (read only: the shared cached style is fine)
  let s = toolkit().styleSheet.buildSharedStyleFor(self)
  self.applyStyle(s)
  self.create()

proc addClass*(self: Component, name: string, invalidate: bool = true, recursive: bool = false)

proc addTypeClasses*(self: Component, typeNames: varargs[string]) =
  ## One CSS class per level of the widget's inheritance chain (plain + dashed), as in Haxe.
  if typeNames.len > 0:
    self.className = typeNames[0]
    self.nodeName = typeNames[0].toLowerAscii()
  for tn in typeNames:
    self.addClass(tn.toLowerAscii(), invalidate = false)
    let dashed = toDashes(tn)
    if dashed != tn.toLowerAscii(): self.addClass(dashed, invalidate = false)

proc newComponent*(): Component =
  result = Component()
  result.initComponent()

proc createLayout(self: Component): Layout =
  if not self.layoutFactory.isNil:
    result = self.layoutFactory()
  else:
    result = newDefaultLayout()
  result.component = self

# CSS Styling and Classes
proc addClass*(self: Component, name: string, invalidate: bool = true, recursive: bool = false) =
  if name.len == 0: return
  if name notin self.classes:
    self.classes.add(name)
    if invalidate:
      self.invalidateComponentStyle()

  if recursive or (self.cascadeActive and name == ":active"):
    for child in self.childComponents:
      child.addClass(name, invalidate, recursive)

proc addClasses*(self: Component, names: openArray[string], invalidate: bool = true, recursive: bool = false) =
  var changed = false
  for name in names:
    if name.len > 0 and name notin self.classes:
      self.classes.add(name)
      changed = true
  if changed and invalidate:
    self.invalidateComponentStyle()

  if recursive:
    for child in self.childComponents:
      child.addClasses(names, invalidate, recursive)

proc removeClass*(self: Component, name: string, invalidate: bool = true, recursive: bool = false) =
  let idx = self.classes.find(name)
  if idx != -1:
    self.classes.delete(idx)
    if invalidate:
      self.invalidateComponentStyle()

  if recursive or (self.cascadeActive and name == ":active"):
    for child in self.childComponents:
      child.removeClass(name, invalidate, recursive)

proc removeClasses*(self: Component, names: openArray[string], invalidate: bool = true, recursive: bool = false) =
  var changed = false
  for name in names:
    let idx = self.classes.find(name)
    if idx != -1:
      self.classes.delete(idx)
      changed = true
  if changed and invalidate:
    self.invalidateComponentStyle()

  if recursive:
    for child in self.childComponents:
      child.removeClasses(names, invalidate, recursive)

proc hasClass*(self: Component, name: string): bool {.inline.} =
  name in self.classes

proc swapClass*(self: Component, classToAdd, classToRemove: string, invalidate: bool = true, recursive: bool = false) =
  var changed = false
  if classToRemove.len > 0:
    let idx = self.classes.find(classToRemove)
    if idx != -1:
      self.classes.delete(idx)
      changed = true
  if classToAdd.len > 0 and classToAdd notin self.classes:
    self.classes.add(classToAdd)
    changed = true
  if changed and invalidate:
    self.invalidateComponentStyle()

  if recursive:
    for child in self.childComponents:
      child.swapClass(classToAdd, classToRemove, invalidate, recursive)

proc `styleNames=`*(self: Component, value: string) =
  if self.styleNames == value: return
  self.styleNames = value
  let tokens = value.splitWhitespace()
  for t in tokens:
    self.addClass(t, invalidate = false)
  self.invalidateComponentStyle()

proc applyInlineStyle*(self: Component, value: string) =
  ## Apply an inline CSS declaration string (e.g. "padding:6px;spacing:4px") to customStyle.
  ## (A `styleString=` setter would be shadowed by the object field of the same name.)
  if value.strip().len == 0: return
  self.styleString = value
  if self.customStyleRaw.isNil: self.customStyle = newStyle()
  let st = newStyle()
  for d in parseDirectives(value): st.applyDirective(d)
  self.customStyle.apply(st)
  self.invalidateComponentStyle()

# Display Tree Management
proc rootComponent*(self: Component): Component =
  var r = self
  while not r.parentComponent.isNil:
    r = r.parentComponent
  r

proc numComponents*(self: Component): int =
  if not self.compositeBuilder.isNil:
    let countOpt = self.compositeBuilder.numComponents()
    if countOpt.isSome: return countOpt.get()
  self.childComponents.len

proc getComponentIndex*(self: Component, child: Component): int =
  ## Haxe Component.getComponentIndex: composite builder first, then own children
  if not self.compositeBuilder.isNil:
    let r = self.compositeBuilder.getComponentIndex(child)
    if r != -1: return r
  self.childComponents.find(child)

proc setComponentIndex*(self: Component, child: Component, index: int) =
  if not self.compositeBuilder.isNil:
    if not self.compositeBuilder.setComponentIndex(child, index).isNil: return
  ComponentBase(self).setComponentIndex(child, index)

proc getComponentAt*(self: Component, index: int): Component =
  if not self.compositeBuilder.isNil:
    let r = self.compositeBuilder.getComponentAt(index)
    if not r.isNil: return r
  if index >= 0 and index < self.childComponents.len: self.childComponents[index] else: nil

proc addComponent*(self: Component, child: Component): Component =
  if child.isNil: return nil
  if not self.compositeBuilder.isNil:
    let v = self.compositeBuilder.addComponent(child)
    if not v.isNil: return v

  child.parentComponent = self
  child.isDisposed = false
  self.childComponents.add(child)

  if self.componentReady:
    child.ready()

  self.assignPositionClasses()
  self.invalidateComponentLayout()

  if self.disabled:
    child.disabled = true

  if not self.compositeBuilder.isNil:
    self.compositeBuilder.onComponentAdded(child)

  var ev = newUIEvent(EventComponentAdded)
  ev.relatedComponent = child
  self.dispatch(ev)
  child.dispatch(newUIEvent(EventComponentAddedToParent))
  child

proc addComponentAt*(self: Component, child: Component, index: int): Component =
  if child.isNil: return nil
  if not self.compositeBuilder.isNil:
    let v = self.compositeBuilder.addComponentAt(child, index)
    if not v.isNil: return v

  child.parentComponent = self
  child.isDisposed = false
  let clampedIndex = clamp(index, 0, self.childComponents.len)
  self.childComponents.insert(child, clampedIndex)

  if self.componentReady:
    child.ready()

  self.assignPositionClasses()
  self.invalidateComponentLayout()

  if self.disabled:
    child.disabled = true

  if not self.compositeBuilder.isNil:
    self.compositeBuilder.onComponentAdded(child)

  var ev = newUIEvent(EventComponentAdded)
  ev.relatedComponent = child
  self.dispatch(ev)
  child.dispatch(newUIEvent(EventComponentAddedToParent))
  child

proc removeComponent*(self: Component, child: Component, dispose: bool = true, invalidate: bool = true): Component =
  if child.isNil: return nil
  if not self.compositeBuilder.isNil:
    let v = self.compositeBuilder.removeComponent(child, dispose, invalidate)
    if not v.isNil: return v

  let idx = self.childComponents.find(child)
  if idx != -1:
    self.childComponents.delete(idx)
    child.parentComponent = nil
    child.depth = -1

    if dispose:
      child.disposeComponent()
    else:
      child.dispatch(newUIEvent(EventHidden))
      child.removeClass(":hover", invalidate = false)

  self.assignPositionClasses(invalidate)
  if invalidate:
    self.invalidateComponentLayout()

  if not self.compositeBuilder.isNil:
    self.compositeBuilder.onComponentRemoved(child)

  var ev = newUIEvent(EventComponentRemoved)
  ev.relatedComponent = child
  self.dispatch(ev)
  child.dispatch(newUIEvent(EventComponentRemovedFromParent))
  child

proc removeComponentAt*(self: Component, index: int, dispose: bool = true, invalidate: bool = true): Component =
  if not self.compositeBuilder.isNil:
    let v = self.compositeBuilder.removeComponentAt(index, dispose, invalidate)
    if not v.isNil: return v
  if index >= 0 and index < self.childComponents.len:
    return self.removeComponent(self.childComponents[index], dispose, invalidate)
  nil

proc removeAllComponents*(self: Component, dispose: bool = true) =
  if not self.compositeBuilder.isNil:
    if self.compositeBuilder.removeAllComponents(dispose):
      return

  while self.childComponents.len > 0:
    let child = self.childComponents[0]
    if dispose:
      child.removeAllComponents(dispose)
    discard self.removeComponent(child, dispose, invalidate = false)
  self.invalidateComponentLayout()

proc assignPositionClasses(self: Component, invalidate: bool = true) =
  var effective: seq[Component] = @[]
  for c in self.childComponents:
    if c.includeInLayout and not c.hidden:
      effective.add(c)

  if effective.len == 1:
    effective[0].addClasses(["first", "last"], invalidate)
    return

  for i, c in effective:
    if i == 0:
      c.swapClass("first", "last", invalidate)
    elif i == effective.len - 1:
      c.swapClass("last", "first", invalidate)
    else:
      c.removeClasses(["first", "last"], invalidate)

var gComponentDisposeHook*: proc(c: Component) {.closure.}
  ## set by services that keep per-component state (the tooltip manager): called first thing when a component is
  ## disposed, while its behaviours and events are still intact, so they can drop timers/entries that refer to it

proc disposeComponent*(self: Component) =
  if self.isDisposed: return
  self.isDisposed = true
  if not gComponentDisposeHook.isNil: gComponentDisposeHook(self)
  self.removeAllComponents(dispose = true)

  if not self.compositeBuilder.isNil:
    self.compositeBuilder.destroy()
    self.compositeBuilder = nil

  if not self.layout.isNil:
    self.layoutVal.component = nil
    self.layoutVal = nil

  if not self.behaviours.isNil:
    self.behaviours.dispose()
    self.behaviours = nil

  self.parentComponent = nil

# Visibility, Hierarchy Walking & Sizing
proc hide*(self: Component) =
  if not self.compositeBuilder.isNil and self.compositeBuilder.hide():
    return
  if not self.hidden:
    self.hidden = true
    if not self.parentComponent.isNil:
      self.parentComponent.invalidateComponentLayout()
    self.dispatch(newUIEvent(EventHidden))

proc show*(self: Component) =
  if not self.compositeBuilder.isNil and self.compositeBuilder.show():
    return
  if self.hidden:
    self.hidden = false
    self.invalidateComponentLayout(self.invalidateRecursivelyOnShow)
    self.invalidateRecursivelyOnShow = false
    if not self.parentComponent.isNil:
      self.parentComponent.invalidateComponentLayout()
    self.dispatch(newUIEvent(EventShown))

proc fadeIn*(self: Component, onEnd: proc() {.closure.} = nil, show: bool = true) =
  ## Haxe Component.fadeIn: the CSS `.fade-in` animation runs and onEnd fires on the animation END event.
  if self.opacity == 1.0:            # already "faded in"
    if not onEnd.isNil: onEnd()
    if show: callLater(proc() = self.show())
    return
  if not self.animatable:            # DEVIATION: no animation END would ever fire, finish immediately
    self.opacity = 1.0
    if show: self.show()
    if not onEnd.isNil: onEnd()
    return
  if not onEnd.isNil or show:
    let prevStart = self.onAnimationStart
    let prevEnd = self.onAnimationEnd
    if show:
      self.onAnimationStart = proc(e: AnimationEvent) =
        self.show()
        self.onAnimationStart = prevStart
    self.onAnimationEnd = proc(e: AnimationEvent) =
      self.removeClass("fade-in")
      self.onAnimationEnd = prevEnd
      if not onEnd.isNil: onEnd()
  self.swapClass("fade-in", "fade-out")

proc fadeOut*(self: Component, onEnd: proc() {.closure.} = nil, hide: bool = true) =
  ## Haxe Component.fadeOut
  if self.opacity == 0.0:            # already "faded out"
    if not onEnd.isNil: onEnd()
    if hide: callLater(proc() = self.hide())
    return
  if not self.animatable:            # DEVIATION: see fadeIn
    if hide: self.hide()
    if not onEnd.isNil: onEnd()
    return
  if not onEnd.isNil or hide:
    let prevEnd = self.onAnimationEnd
    self.onAnimationEnd = proc(e: AnimationEvent) =
      if hide: self.hide()
      self.onAnimationEnd = prevEnd
      self.removeClass("fade-out")
      if not onEnd.isNil: onEnd()
  self.swapClass("fade-out", "fade-in")

proc walkComponents*(self: Component, callback: proc(c: Component): bool {.closure.}) =
  if not callback(self): return
  for child in self.childComponents:
    child.walkComponents(callback)

proc findComponent*[T: Component](self: Component, criteria: string = "", recursive: bool = true): T =
  for child in self.childComponents:
    if criteria.len == 0 or child.id == criteria or child.hasClass(criteria):
      if child of T:
        return T(child)
    if recursive:
      let found = findComponent[T](child, criteria, recursive)
      if not found.isNil:
        return found
  if not self.compositeBuilder.isNil:
    let extra = self.compositeBuilder.findComponent(criteria, recursive, "id")
    if not extra.isNil and extra of T: return T(extra)
  nil

proc findAncestorByType*(self: Component, typeName: string): Component =
  ## Haxe findAncestor(Type): nearest ancestor whose class chain contains `typeName`
  var p = self.parentComponent
  let cls = typeName.toLowerAscii()
  while not p.isNil:
    if p.hasClass(cls): return p
    p = p.parentComponent
  nil

proc findAncestor*[T: Component](self: Component, criteria: string = ""): T =
  var p = self.parentComponent
  while not p.isNil:
    if p of T and (criteria.len == 0 or p.id == criteria or p.hasClass(criteria)): return T(p)
    p = p.parentComponent
  nil

proc findComponents*[T: Component](self: Component, styleName: string = "", maxDepth: int = 5): seq[T] =
  result = @[]
  if maxDepth <= 0: return
  for child in self.childComponents:
    if (styleName.len == 0 or child.hasClass(styleName)) and child of T:
      result.add(T(child))
    let sub = findComponents[T](child, styleName, maxDepth - 1)
    result.add(sub)
  if not self.compositeBuilder.isNil:
    for c in self.compositeBuilder.findComponents(styleName, maxDepth):
      if c of T: result.add(T(c))

proc hitTest*(self: Component, left, top: float, allowZeroSized: bool = false): bool =
  if self.hidden: return false
  procCall self.ComponentBase.hitTest(left, top)

# Validation Passes ----------------------------------------------------------
proc autoSize*(self: Component): bool =
  if not self.componentReady or self.layout.isNil: return false
  self.layout.autoSize()

proc validateComponentAutoSize(self: Component): bool =
  ## True if the size calculated has changed and auto-size is enabled.
  if self.layout.isNil: return false
  let aw = self.autoWidth()
  let ah = self.autoHeight()
  if aw or ah:
    let s = self.layout.calcAutoSize()
    if aw and some(s.width) != self.compWidth:
      self.compWidth = some(s.width); result = true
    if ah and some(s.height) != self.compHeight:
      self.compHeight = some(s.height); result = true

proc maxFromParents(self: Component, horizontal: bool, pct: float): float =
  var p: Component = self
  var mx = 0.0
  while not p.isNil:
    let hasPct = (if horizontal: p.style.maxPercentWidth.isSome else: p.style.maxPercentHeight.isSome)
    if not p.style.isNil and not hasPct:
      mx += (if horizontal: p.width() else: p.height())
      break
    if not p.style.isNil and p != self:
      mx -= (if horizontal: p.style.paddingLeft.get(0.0) + p.style.paddingRight.get(0.0)
             else: p.style.paddingTop.get(0.0) + p.style.paddingBottom.get(0.0))
    p = p.parentComponent
  (mx * pct) / 100.0

proc setConstrained(self: Component, horizontal: bool, v: float) =
  if horizontal:
    self.compWidth = some(v); self.actualWidth = some(v); self.userWidth = some(v)
  else:
    self.compHeight = some(v); self.actualHeight = some(v); self.userHeight = some(v)

proc enforceSizeConstraints(self: Component) =
  let st = self.style
  if st.isNil: return
  let w = self.componentWidth()
  let h = self.componentHeight()
  if st.minWidth.isSome and w < st.minWidth.get(): self.setConstrained(true, st.minWidth.get())
  if st.maxWidth.isSome and st.maxPercentWidth.isNone and self.componentWidth() > st.maxWidth.get():
    self.setConstrained(true, st.maxWidth.get())
  elif st.maxWidth.isNone and st.maxPercentWidth.isSome:
    let mx = self.maxFromParents(true, st.maxPercentWidth.get())
    if mx > 0 and self.componentWidth() > mx: self.setConstrained(true, mx)
  if st.minHeight.isSome and h < st.minHeight.get(): self.setConstrained(false, st.minHeight.get())
  if st.maxHeight.isSome and st.maxPercentHeight.isNone and self.componentHeight() > st.maxHeight.get():
    self.setConstrained(false, st.maxHeight.get())
  elif st.maxHeight.isNone and st.maxPercentHeight.isSome:
    let mx = self.maxFromParents(false, st.maxPercentHeight.get())
    if mx > 0 and self.componentHeight() > mx: self.setConstrained(false, mx)

proc applyInitialSize(self: Component, st: Style) =
  if st.isNil or self.initialSizeApplied: return
  if (st.initialWidth.isSome or st.initialPercentWidth.isSome) and self.width() <= 0 and self.percentWidth().isNone:
    if st.initialWidth.isSome: self.width = st.initialWidth.get(); self.initialSizeApplied = true
    elif st.initialPercentWidth.isSome: self.percentWidth = st.initialPercentWidth; self.initialSizeApplied = true
  if (st.initialHeight.isSome or st.initialPercentHeight.isSome) and self.height() <= 0 and self.percentHeight().isNone:
    if st.initialHeight.isSome: self.height = st.initialHeight.get(); self.initialSizeApplied = true
    elif st.initialPercentHeight.isSome: self.percentHeight = st.initialPercentHeight; self.initialSizeApplied = true

proc handleSize(self: Component) =
  ## backend hook equivalent (ComponentImpl.handleSize): clip rect follows size when style.clip
  let w = self.componentWidth(); let h = self.componentHeight()
  if w <= 0 or h <= 0 or self.style.isNil: return
  if self.style.clip.isSome and self.style.clip.get():
    self.componentClipRect = newRectangle(0, 0, w, h)

proc setComponentAnimation*(self: Component, value: Animation) =
  ## Haxe Component.componentAnimation setter
  if self.animatable and self.componentAnimation != RootRef(value):
    if not self.componentAnimation.isNil: Animation(self.componentAnimation).stop()
    self.componentAnimation = value

proc applyAnimationKeyFrame(self: Component, kf: AnimationKeyFrames, options: AnimationOptions) =
  if not self.animatable or options.isNil or options.duration == 0.0: return
  if not self.componentAnimation.isNil:
    let cur = Animation(self.componentAnimation)
    if cur.name == kf.id and cur.compareToOptions(options): return
  if self.hasEvent(EventAnimationStart): self.dispatch(newAnimationEvent(EventAnimationStart))
  let anim = createWithKeyFrames(kf, self, options)
  self.setComponentAnimation(anim)
  anim.run(proc() =
    if self.hasEvent(EventAnimationEnd): self.dispatch(newAnimationEvent(EventAnimationEnd)))

method applyStyle*(self: Component, s: Style) =
  if s.isNil: return
  self.applyInitialSize(s)
  if s.left.isSome: self.left = s.left.get()
  if s.top.isSome: self.top = s.top.get()
  if s.percentWidth.isSome:
    self.userWidth = none(float); self.compWidth = none(float)
    self.percentWidth = s.percentWidth
    self.stylePercentWidth = true
    if not self.parentComponent.isNil: self.parentComponent.invalidateComponentLayout()
  elif self.stylePercentWidth and s.width.isNone:
    self.stylePercentWidth = false
    self.percentWidth = none(float)
    self.compWidth = none(float)
    if not self.parentComponent.isNil: self.parentComponent.invalidateComponentLayout()
  if s.percentHeight.isSome:
    self.userHeight = none(float); self.compHeight = none(float)
    self.percentHeight = s.percentHeight
    self.stylePercentHeight = true
    if not self.parentComponent.isNil: self.parentComponent.invalidateComponentLayout()
  elif self.stylePercentHeight and s.height.isNone:
    self.stylePercentHeight = false
    self.percentHeight = none(float)
    self.compHeight = none(float)
    if not self.parentComponent.isNil: self.parentComponent.invalidateComponentLayout()
  if s.width.isSome:
    self.percentWidth = none(float)
    self.width = s.width.get()
  if s.height.isSome:
    self.percentHeight = none(float)
    self.height = s.height.get()
  if s.native.isSome: self.native = s.native.get()
  if s.hidden.isSome:
    if s.hidden.get(): self.hide() else: self.show()
  if s.includeInLayout.isSome: self.includeInLayout = s.includeInLayout.get()
  if not self.pauseAnimationStyleChanges:
    if s.animationName.isSome:
      let anims = toolkit().styleSheet.animations()
      if anims.hasKey(s.animationName.get()):
        self.applyAnimationKeyFrame(anims[s.animationName.get()], s.animationOptions)
    elif not self.componentAnimation.isNil:
      self.setComponentAnimation(nil)
  if not self.compositeBuilder.isNil: self.compositeBuilder.applyStyle(s)

method initializeComponent*(self: Component) =
  if self.layout.isNil: self.layout = self.createLayout()
  self.isInitialized = true
  if not self.compositeBuilder.isNil: self.compositeBuilder.onInitialize()
  if self.hasEvent(EventInitialize):
    self.dispatch(newUIEvent(EventInitialize))

method validateInitialSize*(self: Component, isInitialized: bool) =
  if not isInitialized and not self.style.isNil:
    self.applyInitialSize(self.style)

method validateComponentData*(self: Component) =
  self.behaviours.validateData()
  if not self.compositeBuilder.isNil: self.compositeBuilder.validateComponentData()

method validateComponentStyle*(self: Component) =
  # the style of components of the same kind is shared (see buildSharedStyleFor): only components with a
  # stylesheet of their own or a custom style get a private copy to apply those on
  var s = toolkit().styleSheet.buildSharedStyleFor(self)
  let hasOwnSheet = not self.styleSheet.isNil
  let hasCustom = not self.customStyleRaw.isNil and not self.customStyle.equalTo(noOverrides)
  if hasOwnSheet or hasCustom:
    s = s.clone()
    if hasOwnSheet: s.apply(StyleSheet(self.styleSheet).buildStyleFor(self, newStyle()))
    if hasCustom: s.apply(self.customStyle)
  if self.style.isNil or not self.style.equalTo(s):
    var marginsChanged = false
    var bordersChanged = false
    if not self.style.isNil:
      if not self.parentComponent.isNil:
        marginsChanged = self.style.marginLeft != s.marginLeft or self.style.marginRight != s.marginRight or
                         self.style.marginTop != s.marginTop or self.style.marginBottom != s.marginBottom
      bordersChanged = self.style.borderSize != s.borderSize
    self.style = s
    for td in [TextBase(self.textDisplay), TextBase(self.textInput)]:
      if not td.isNil: td.textStyle = s
    self.applyStyle(s)
    self.handleSize()
    if bordersChanged: self.invalidateComponentLayout()
    if marginsChanged and not self.parentComponent.isNil: self.parentComponent.invalidateComponentLayout()

method validateDisplayObjects*(self: Component, textDisplay, textInput, imageDisplay: bool) =
  if textDisplay and not self.textDisplay.isNil: self.textDisplay.validateComponent()
  if textInput and not self.textInput.isNil: self.textInput.validateComponent()
  if imageDisplay and not self.imageDisplay.isNil: self.imageDisplay.validateComponent()

method validateComponentPosition*(self: Component) =
  self.dispatch(newUIEvent(EventMove))

method validateComponentLayout*(self: Component): bool =
  ## Returns true if the size has changed.
  if self.layout.isNil: self.layout = self.createLayout()
  self.layout.refresh()
  while self.validateComponentAutoSize():
    self.layout.refresh()
  if self.compWidth != self.actualWidth or self.compHeight != self.actualHeight:
    self.actualWidth = self.compWidth
    self.actualHeight = self.compHeight
    self.enforceSizeConstraints()
    if not self.parentComponent.isNil: self.parentComponent.invalidateComponentLayout()
    self.handleSize()
    self.dispatch(newUIEvent(EventResize))
    result = true
  if not self.compositeBuilder.isNil:
    result = self.compositeBuilder.validateComponentLayout() or result

proc getDepth(c: Component): int =
  var cur = c
  while not cur.parentComponent.isNil:
    cur = cur.parentComponent
    inc result

proc ready*(self: Component) =
  self.depth = self.getDepth()
  if self.isComponentInvalid():
    self.invalidateCount = 0
    validation_manager.instance().add(ComponentRoot(self))
  if self.componentReady: return
  self.componentReady = true

  for child in self.childComponents:
    child.ready()

  self.invalidateComponent()
  self.behaviours.ready()
  self.behaviours.update()
  self.onReady()

  callLater(proc() =
    self.invalidateComponentData()
    self.invalidateComponentStyle()
    if not self.compositeBuilder.isNil:
      self.compositeBuilder.onReady()
    self.dispatch(newUIEvent(EventReady))
    if not self.hidden:
      self.dispatch(newUIEvent(EventShown))
  )
