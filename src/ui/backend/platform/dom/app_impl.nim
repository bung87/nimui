## Browser platform: owns the host container element, translates browser events into the shared
## input layer (backend/input_impl), and drives the same frame pump as the SDL app
## (timers -> deferred calls -> validation -> sync to DOM when something changed).
import std/[options, dom, tables]
import ../../../core/screen
import ../../toolkit_options
import ../../../util/timer
import ../../../util/render_state
import ../../../util/event_map
import ../../../events/ui_event
import ../../app_base
export app_base
import ../../input_impl
import ../../file_dialog_hooks
import ../../text_input_hooks
import ../../toolkit_init
import ../../screen_impl            # renderer selector: FrameBuffer / renderFrame / pumpFrame
import ../../render_hooks
import ../../web/dom_util

type
  AppImpl* = ref object of AppBase
    running: bool
    graceFrames: int
    lastRenderMs: float
    forceRender*: bool
    renderCount*: int
    frameBuffer: FrameBuffer
    backgroundColor*: BackgroundColor

proc newAppImpl*(): AppImpl =
  result = AppImpl()
  result.events = newEventMap()
  result.options = newToolkitOptions()
  result.frameBuffer = newFrameBuffer(0, 0)
  result.backgroundColor = defaultBackground()

proc listen(target: Element, ev: cstring, cb: proc(e: Event) {.closure.}) {.importjs: "#.addEventListener(#, #, {passive: false})".}
proc listenWindow(ev: cstring, cb: proc(e: Event) {.closure.}) {.importjs: "window.addEventListener(#, #, {passive: false})".}
proc evX(e: Event): float {.importjs: "#.clientX".}
proc evY(e: Event): float {.importjs: "#.clientY".}
proc evButton(e: Event): int {.importjs: "#.button".}
proc evKeyCode(e: Event): int {.importjs: "#.keyCode".}
proc evDeltaY(e: Event): float {.importjs: "#.deltaY".}
proc evDeltaMode(e: Event): int {.importjs: "#.deltaMode".}
proc evCtrl(e: Event): bool {.importjs: "(function(e){ return e.ctrlKey || e.metaKey; })(#)".}
proc evShift(e: Event): bool {.importjs: "#.shiftKey".}
proc evAlt(e: Event): bool {.importjs: "#.altKey".}
proc evTouchX(e: Event): float {.importjs: "(function(e){ return e.changedTouches[0] ? e.changedTouches[0].clientX : 0; })(#)".}
proc evTouchY(e: Event): float {.importjs: "(function(e){ return e.changedTouches[0] ? e.changedTouches[0].clientY : 0; })(#)".}
# the touch that is tracked: the one that started the gesture (other fingers are ignored) -- coordinates are taken from it
proc evTouchStartId(e: Event): int {.importjs: "(function(e){ return e.changedTouches[0] ? e.changedTouches[0].identifier : -1; })(#)".}
proc evHasTouchId(e: Event, id: int): bool {.importjs: "(function(e, id){ for (var i = 0; i < e.changedTouches.length; i++) if (e.changedTouches[i].identifier === id) return true; return false; })(#, #)".}
proc evTouchXOf(e: Event, id: int): float {.importjs: "(function(e, id){ for (var i = 0; i < e.changedTouches.length; i++) if (e.changedTouches[i].identifier === id) return e.changedTouches[i].clientX; return 0; })(#, #)".}
proc evTouchYOf(e: Event, id: int): float {.importjs: "(function(e, id){ for (var i = 0; i < e.changedTouches.length; i++) if (e.changedTouches[i].identifier === id) return e.changedTouches[i].clientY; return 0; })(#, #)".}
proc evPrevent(e: Event) {.importjs: "#.preventDefault()".}
proc rectLeft(e: Element): float {.importjs: "#.getBoundingClientRect().left".}
proc rectTop(e: Element): float {.importjs: "#.getBoundingClientRect().top".}
proc setDirtyHook(cb: proc() {.closure.}) {.importjs: "window.__nimuiDirty = #".}
proc raf(cb: proc(t: float) {.closure.}) {.importjs: "requestAnimationFrame(#)".}
proc setTitle(t: cstring) {.importjs: "document.title = #".}
proc clipboardWrite(t: cstring) {.importjs: "(navigator.clipboard && navigator.clipboard.writeText(#).catch(function(){}))".}

var lastClip = ""   # browsers only expose the clipboard asynchronously: cache what we copied / what was pasted
proc onClipboardEvent(ev: cstring, cb: proc(text: cstring) {.closure.}) {.importjs: "window.addEventListener(#, function(e){ var t = ''; try { t = (e.clipboardData && e.clipboardData.getData('text')) || ''; } catch (x) {} (#)(t); })".}

proc applySize(self: AppImpl, notify: bool) =
  let scr = screen.instance()
  let root = rootElement()
  let w = if self.options.width > 0 and not self.options.backendOptions.hasKey("fillWindow"): float(self.options.width) else: windowWidth()
  let h = if self.options.height > 0 and not self.options.backendOptions.hasKey("fillWindow"): float(self.options.height) else: windowHeight()
  root.setCss(cstring("position:absolute;left:0;top:0;overflow:hidden;width:" & $int(w) & "px;height:" & $int(h) &
                      "px;user-select:none;-webkit-user-select:none;touch-action:none;"))
  scr.width = w; scr.height = h
  if notify:
    scr.resizeRootComponents()
    scr.refreshStyleRootComponents()
    scr.invalidateAll()

method init*(self: AppImpl, onReady: proc() {.closure.}) =
  let root = rootElement()
  document.body.setCss("margin:0;padding:0;overflow:hidden;")
  let scr = screen.instance()
  if self.options.title.len > 0:
    scr.title = self.options.title
    setTitle(cstring(self.options.title))
  self.applySize(false)
  setDirtyHook(proc() = markDirty())

  proc local(e: Event, x, y: float): (float, float) = (x - rectLeft(root), y - rectTop(root))
  proc mods(e: Event) =
    input_impl.ctrlDown = evCtrl(e); input_impl.shiftDown = evShift(e); input_impl.altDown = evAlt(e)

  root.listen("mousemove", proc(e: Event) =
    markDirty(); mods(e)
    let (x, y) = local(e, evX(e), evY(e))
    handleMouseMove(x, y))
  root.listen("mousedown", proc(e: Event) =
    markDirty(); mods(e)
    let (x, y) = local(e, evX(e), evY(e))
    let b = evButton(e)            # DOM: 0 left, 1 middle, 2 right -> Kha: 0 left, 1 right, 2 middle
    handleMouseButton(true, (if b == 1: 2 elif b == 2: 1 else: b), x, y))
  listenWindow("mouseup", proc(e: Event) =
    markDirty(); mods(e)
    let (x, y) = local(e, evX(e), evY(e))
    let b = evButton(e)
    handleMouseButton(false, (if b == 1: 2 elif b == 2: 1 else: b), x, y))
  root.listen("wheel", proc(e: Event) =
    markDirty(); mods(e); evPrevent(e)
    let (x, y) = local(e, evX(e), evY(e))
    handleMouseWheel(evDeltaY(e), x, y))   # DOM deltaY > 0 = scroll down = SDL y < 0 (SDL app passes -y)
  root.listen("contextmenu", proc(e: Event) = evPrevent(e))
  var activeTouch = -1       # identifier of the finger that drives the pointer (-1 = none)
  root.listen("touchstart", proc(e: Event) =
    markDirty(); evPrevent(e)
    if activeTouch != -1: return                       # a second finger does not start another press
    activeTouch = evTouchStartId(e)
    let (x, y) = local(e, evTouchX(e), evTouchY(e))
    handleMouseMove(x, y); handleMouseButton(true, 0, x, y))
  root.listen("touchmove", proc(e: Event) =
    markDirty(); evPrevent(e)
    if activeTouch == -1 or not evHasTouchId(e, activeTouch): return
    let (x, y) = local(e, evTouchXOf(e, activeTouch), evTouchYOf(e, activeTouch))
    handleMouseMove(x, y))
  let endTouch = proc(e: Event) =
    markDirty(); evPrevent(e)
    if activeTouch == -1 or not evHasTouchId(e, activeTouch): return
    let (x, y) = local(e, evTouchXOf(e, activeTouch), evTouchYOf(e, activeTouch))
    activeTouch = -1
    handleMouseButton(false, 0, x, y)
  root.listen("touchend", endTouch)
  root.listen("touchcancel", endTouch)                 # the browser took the gesture over: never leave the button pressed
  listenWindow("keydown", proc(e: Event) =
    markDirty(); mods(e)
    let code = evKeyCode(e)
    if code == 9: evPrevent(e)                      # Tab: focus traversal is done by the toolkit
    handleKey(true, code))
  listenWindow("keyup", proc(e: Event) =
    markDirty(); mods(e)
    handleKey(false, evKeyCode(e)))
  listenWindow("resize", proc(e: Event) =
    markDirty()
    self.applySize(true))

  setCursorHook = proc(name: string) =
    let css = case name
      of "": "default"
      of "hand": "pointer"
      of "ibeam", "text": "text"
      else: name
    root.style.cursor = cstring(css)
  clipboardSetHook = proc(text: string) =
    lastClip = text
    clipboardWrite(cstring(text))
  clipboardGetHook = proc(): string = lastClip
  onClipboardEvent("paste", proc(text: cstring) = (if text.len > 0: lastClip = $text))

  render_hooks.onFontLoaded = proc() =
    scr.refreshStyleRootComponents()
    scr.invalidateAll()
    markDirty()
  applyCurrentTheme()
  self.running = true
  onReady()

proc recordSyncTime(ms: float) =
  ## exposed for tests/profiling: window.__nimuiStats = {syncs, lastMs, maxMs}
  {.emit: "var st = (window.__nimuiStats = window.__nimuiStats || {syncs: 0, lastMs: 0, maxMs: 0, totalMs: 0}); st.syncs++; st.lastMs = `ms`; st.totalMs += `ms`; if (`ms` > st.maxMs) st.maxMs = `ms`;".}

proc hideLoadingIndicator() =
  ## a page may contain an element with id "nimui-loading" (spinner shown while the bundle downloads/starts):
  ## it fades out once the first frames are on screen
  {.emit: """
  var el = document.getElementById('nimui-loading');
  if (el) { el.style.transition = 'opacity .25s'; el.style.opacity = '0'; setTimeout(function() { if (el.parentNode) el.parentNode.removeChild(el); }, 300); }
  """.}

proc frame(self: AppImpl, nowMs: float) =
  pumpFileDialogResults()
  pumpFrame(nowMs)
  if gRenderDirty:
    self.graceFrames = 2
    gRenderDirty = false
  if self.graceFrames > 0 or nowMs - self.lastRenderMs > 500.0 or self.forceRender:
    if self.graceFrames > 0: dec self.graceFrames
    self.lastRenderMs = nowMs
    self.forceRender = false
    inc self.renderCount
    if self.renderCount == 2: hideLoadingIndicator()
    let t0 = jsNow()
    renderFrame(self.frameBuffer, self.backgroundColor)
    recordSyncTime(jsNow() - t0)

method start*(self: AppImpl) =
  proc step(t: float) =
    if not self.running: return
    self.frame(t)
    raf(step)
  raf(step)

method exit*(self: AppImpl) =
  self.running = false
