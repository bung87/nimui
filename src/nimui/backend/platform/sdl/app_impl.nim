## SDL3 platform: window, event loop, presenting the renderer's raster frame, cursors, clipboard,
## native file dialogs and text-input hooks. Knows nothing about *how* the frame is drawn.

import std/[options, os, strutils]
from std/times import epochTime
import ../../../core/screen
import ../../toolkit_options
import ../../../util/timer
import ../../../call_later
import ../../../util/render_state
import ../../../validation/validation_manager
import ../../../events/ui_event
import ../../../events/mouse_event
import ../../../events/keyboard_event
import ../../app_base
export app_base
import ../../../util/event_map
import ../../screen_impl            # renderer selector: FrameBuffer / renderFrame / pumpFrame
import ../../input_impl
import ../../toolkit_init

import ../../../sdl3
import ../../text_input_hooks
import ../../file_dialog_hooks
import std/tables
import ../../../styles/composite_style_sheet

var fileDialogKeep: Table[int, (seq[string], seq[DialogFileFilter])]

proc sdlFileDialogCallback(userdata: pointer, filelist: cstringArray, filter: cint) {.cdecl.} =
  {.cast(gcsafe).}:
    let id = cast[int](userdata)
    if filelist.isNil or filelist[0].isNil:
      deliverFileDialogResult(id, cstring(""), true)
    else:
      var joined = ""
      var i = 0
      while not filelist[i].isNil:
        if i > 0: joined.add '\n'
        joined.add $filelist[i]
        inc i
      deliverFileDialogResult(id, cstring(joined), false)


type
  AppImpl* = ref object of AppBase
    window: Window
    renderer: Renderer
    texture: Texture
    screenImage*: FrameBuffer
    running: bool
    uiScaleVal: float        # UI scale in use (display scale of the window's display, see computeUiScale)
    backgroundColor*: BackgroundColor
    cursors: array[SystemCursor.low .. SystemCursor.high, Cursor]
    currentCursor: string
    graceFrames: int
    lastRenderMs: float
    forceRender*: bool
    renderCount*: int      ## frames actually rendered (dirty-flag loop)
    statRaster, statPresent: float   ## NIMUI_FRAMESTATS=1: accumulated ms in renderFrame / present
    statFrames: int
    statStart: float

proc newAppImpl*(): AppImpl =
  result = AppImpl()
  result.events = newEventMap()
  result.options = newToolkitOptions()
  result.backgroundColor = defaultBackground()

# SDL keycode -> JS/Kha style key code (Enter=13, Left=37, A=65, ...)
proc mapKey(key: uint32, scancode: int): int =
  if key >= 97 and key <= 122: return int(key) - 32            # a..z -> A..Z
  if key >= 48 and key <= 57: return int(key)                  # 0..9
  case key
  of 13: return 13
  of 27: return 27
  of 8: return 8
  of 9: return 9
  of 32: return 32
  of 127: return 46
  else: discard
  case scancode
  of 79: 39
  of 80: 37
  of 81: 40
  of 82: 38
  of 74: 36
  of 77: 35
  of 75: 33
  of 78: 34
  of 73: 45
  of 76: 46
  of 88: 13
  of 224, 228: 17
  of 225, 229: 16
  of 226, 230: 18
  of 58 .. 69: 112 + (scancode - 58)
  of 89 .. 97: 97 + (scancode - 89)   # keypad 1..9
  of 98: 96
  else: int(key and 0xFFFF)

proc cursorFor(name: string): SystemCursor =
  case name
  of "pointer": SYSTEM_CURSOR_POINTER
  of "text": SYSTEM_CURSOR_TEXT
  of "col-resize", "ew-resize": SYSTEM_CURSOR_EW_RESIZE
  of "row-resize", "ns-resize": SYSTEM_CURSOR_NS_RESIZE
  of "move": SYSTEM_CURSOR_MOVE
  of "not-allowed": SYSTEM_CURSOR_NOT_ALLOWED
  of "wait": SYSTEM_CURSOR_WAIT
  of "crosshair": SYSTEM_CURSOR_CROSSHAIR
  else: SYSTEM_CURSOR_DEFAULT

proc recreateTexture(self: AppImpl, w, h: int) =
  if not self.texture.isNil: destroyTexture(self.texture)
  self.screenImage = newFrameBuffer(w, h)
  invalidateAllPaint()
  self.texture = createTexture(self.renderer, PIXELFORMAT_ABGR8888, TEXTUREACCESS_STREAMING, cint(w), cint(h))
  if not self.texture.isNil:
    discard setTextureScaleMode(self.texture, SCALEMODE_NEAREST)

proc onResize(self: AppImpl) =
  var w, h: cint
  if getWindowSizeInPixels(self.window, w, h) and w > 0 and h > 0:
    let scr = screen.instance()
    scr.width = float(w); scr.height = float(h)
    self.recreateTexture(int(w), int(h))
    scr.resizeRootComponents()
    scr.refreshStyleRootComponents()
    scr.invalidateAll()

proc computeUiScale(self: AppImpl): float =
  ## UI scale: NIMUI_SCALE (env) > options.scaleX (when set above 1) > the display scale SDL reports for the window
  ## (macOS Retina 2.0, Windows/Linux 125%/150%... when the window has a high pixel density back buffer).
  let env = getEnv("NIMUI_SCALE")
  if env.len > 0:
    try:
      let v = parseFloat(env)
      if v > 0: return v
    except ValueError: discard
  if self.options.scaleX > 1.0: return self.options.scaleX
  if self.window.isNil: return 1.0
  var s = float(getWindowDisplayScale(self.window))
  if s <= 0: s = float(getWindowPixelDensity(self.window))
  if s <= 0: 1.0 else: s

proc present(self: AppImpl, rects: seq[Rect4]) =
  ## uploads the rectangles that changed and shows the texture
  if self.texture.isNil: return
  let img = self.screenImage
  for q in rects:
    var r = Rect(x: cint(q.x0), y: cint(q.y0), w: cint(q.x1 - q.x0), h: cint(q.y1 - q.y0))
    let px = cast[ptr UncheckedArray[uint8]](addr img.data[q.y0 * img.width + q.x0])
    discard updateTexture(self.texture, addr r, px, cint(img.width * 4))
  discard renderClear(self.renderer)
  discard renderTexture(self.renderer, self.texture, nil, nil)
  discard renderPresent(self.renderer)

let gFrameStats = getEnv("NIMUI_FRAMESTATS").len > 0   ## prints frames/s and raster/present cost every 2 s

method init*(self: AppImpl, onReady: proc() {.closure.}) =
  let opts = self.options
  let winW = if opts.width > 0: cint(opts.width) else: 800.cint
  let winH = if opts.height > 0: cint(opts.height) else: 600.cint
  let titleStr = if opts.title.len > 0: opts.title else: "nimui"

  if not init(INIT_VIDEO):
    raise newException(IOError, "Failed to initialize SDL3: " & $getError())
  self.window = createWindow(titleStr.cstring, winW, winH, WINDOW_RESIZABLE or WINDOW_HIGH_PIXEL_DENSITY)
  if self.window.isNil:
    raise newException(IOError, "Failed to create SDL window: " & $getError())
  # NIMUI_RENDER_DRIVER=software|opengl|... picks the SDL renderer (frames are rasterised on the CPU, so "software" avoids loading a GL driver)
  let driver = getEnv("NIMUI_RENDER_DRIVER")
  self.renderer = createRenderer(self.window, if driver.len > 0: driver.cstring else: nil)
  if self.renderer.isNil:
    raise newException(IOError, "Failed to create SDL renderer: " & $getError())
  discard setRenderVSync(self.renderer, 1)

  let scr = screen.instance()
  scr.title = titleStr
  # the renderer draws at backing-store pixel size (window points x pixel density), not at window point size
  self.onResize()
  if opts.minWidth > 0 and opts.minHeight > 0:
    discard setWindowMinimumSize(self.window, cint(opts.minWidth), cint(opts.minHeight))

  setCursorHook = proc(name: string) =
    if name == self.currentCursor: return
    self.currentCursor = name
    let id = cursorFor(name)
    if self.cursors[id].isNil: self.cursors[id] = createSystemCursor(id)
    discard setCursor(self.cursors[id])
  textInputStartHook = proc() = discard startTextInput(self.window)
  textInputStopHook = proc() = discard stopTextInput(self.window)
  fileDialogHook = proc(kind: FileDialogKind, id: int, title: string, filters: seq[FileDialogFilter],
                        defaultLocation: string, multiple: bool) =
    # strings/filters must outlive the (asynchronous) native dialog: keep them until the result arrives
    var strs: seq[string] = @[defaultLocation]
    var fl: seq[DialogFileFilter]
    for f in filters: strs.add f.name; strs.add f.pattern
    for i in 0 ..< filters.len:
      fl.add DialogFileFilter(name: strs[1 + i * 2].cstring, pattern: strs[2 + i * 2].cstring)
    fileDialogKeep[id] = (strs, fl)
    let loc = if defaultLocation.len > 0: fileDialogKeep[id][0][0].cstring else: nil
    let fptr = if fl.len > 0: addr fileDialogKeep[id][1][0] else: nil
    case kind
    of fdOpenFile: showOpenFileDialog(sdlFileDialogCallback, cast[pointer](id), self.window, fptr, cint(fl.len), loc, multiple)
    of fdSaveFile: showSaveFileDialog(sdlFileDialogCallback, cast[pointer](id), self.window, fptr, cint(fl.len), loc)
    of fdOpenFolder: showOpenFolderDialog(sdlFileDialogCallback, cast[pointer](id), self.window, loc, multiple)
  clipboardGetHook = proc(): string =
    let t = getClipboardText()
    if t.isNil: "" else: $t
  clipboardSetHook = proc(text: string) = discard setClipboardText(text.cstring)

  self.uiScaleVal = self.computeUiScale()
  setStyleScale(self.uiScaleVal)            # before the theme: CSS px, theme variables, XML sizes follow it
  applyCurrentTheme()
  self.running = true
  onReady()

proc pixelPoint(self: AppImpl, x, y: float): (float, float) =
  ## SDL reports mouse positions in window points; the toolkit works in backing-store pixels.
  if self.window.isNil: return (x, y)
  let d = float(getWindowPixelDensity(self.window))
  if d > 0: (x * d, y * d) else: (x, y)

proc refreshScale(self: AppImpl) =
  ## the window moved to a display with another scale: restyle with the new scale and let the app rebuild
  ## size-dependent UI (`options.onScaleChanged`)
  let old = self.uiScaleVal
  let nw = self.computeUiScale()
  if abs(nw - old) < 0.01: return
  self.uiScaleVal = nw
  setStyleScale(nw)
  reapplyTheme()
  self.onResize()
  if not self.options.onScaleChanged.isNil: self.options.onScaleChanged(old, nw)

proc handleSdlEvent(self: AppImpl, event: var Event) =
  case event.type
  of EVENT_QUIT, EVENT_WINDOW_CLOSE_REQUESTED:
    # `onCloseRequest` can veto (return false), e.g. to keep a window with unsaved changes open
    if self.options.onCloseRequest.isNil or self.options.onCloseRequest(): self.running = false
  of EVENT_MOUSE_MOTION:
    let (mx, my) = self.pixelPoint(event.motion.x, event.motion.y)
    handleMouseMove(mx, my)
  of EVENT_MOUSE_BUTTON_DOWN, EVENT_MOUSE_BUTTON_UP:
    let b = event.button
    let kha = case b.button
      of 1: mouseLeft
      of 3: mouseRight
      else: mouseMiddle
    let (bx, by) = self.pixelPoint(b.x, b.y)
    handleMouseButton(b.down, kha, bx, by)
  of EVENT_MOUSE_WHEEL:
    let w = event.wheel
    let (wx, wy) = self.pixelPoint(w.mouse_x, w.mouse_y)
    handleMouseWheel(-w.y, wx, wy)
  of EVENT_KEY_DOWN, EVENT_KEY_UP:
    let k = event.key
    let md = uint32(k.`mod`)
    # Ctrl; on macOS the Command key (GUI) plays the same role for copy/paste/select-all shortcuts
    ctrlDown = (md and 0x00C0'u32) != 0
    when defined(macosx):
      ctrlDown = ctrlDown or (md and 0x0C00'u32) != 0
    shiftDown = (md and 0x0003'u32) != 0
    altDown = (md and 0x0300'u32) != 0
    if not (k.repeat and false):
      handleKey(k.down, mapKey(uint32(k.key), int(k.scancode)))
  of EVENT_TEXT_INPUT:
    if not event.text.text.isNil: handleTextInput($event.text.text)
  of EVENT_WINDOW_RESIZED, EVENT_WINDOW_PIXEL_SIZE_CHANGED:
    self.onResize()
  of EVENT_WINDOW_EXPOSED, EVENT_WINDOW_RESTORED, EVENT_WINDOW_SHOWN:
    self.forceRender = true          # contents may have been lost: repaint and present everything
  of EVENT_WINDOW_DISPLAY_SCALE_CHANGED:
    self.refreshScale()
  else: discard

proc frame*(self: AppImpl) =
  ## one iteration: events -> timers/validation -> render -> present
  var event: Event
  while pollEvent(event):
    markDirty()
    self.handleSdlEvent(event)
  pumpFileDialogResults()
  let now = float(getTicks())
  pumpFrame(now)
  if gRenderDirty:
    self.graceFrames = 2
    gRenderDirty = false
  if self.graceFrames > 0 or now - self.lastRenderMs > 500.0 or self.forceRender:
    if self.graceFrames > 0: dec self.graceFrames
    self.lastRenderMs = now
    let full = self.forceRender      # e.g. the window was exposed: repaint everything
    self.forceRender = false
    inc self.renderCount
    if gFrameStats:
      let t0 = epochTime()
      let r = renderFrameDamage(self.screenImage, self.backgroundColor, full)
      let t1 = epochTime()
      if not r.skip: self.present(r.rects)
      let t2 = epochTime()
      self.statRaster += (t1 - t0) * 1000; self.statPresent += (t2 - t1) * 1000; inc self.statFrames
      if self.statStart == 0: self.statStart = t0
      if t2 - self.statStart >= 2.0:
        echo "frames/s ", float(self.statFrames) / (t2 - self.statStart), "  raster ms/frame ", self.statRaster / float(self.statFrames), "  present ms/frame ", self.statPresent / float(self.statFrames), "  (damage: full ", gStats.full, " partial ", gStats.partial, " skipped ", gStats.skipped, " avg partial area ", (if gStats.partial > 0: gStats.area div gStats.partial else: 0), " px of ", self.screenImage.width * self.screenImage.height, ")"
        self.statRaster = 0; self.statPresent = 0; self.statFrames = 0; self.statStart = t2
    else:
      let r = renderFrameDamage(self.screenImage, self.backgroundColor, full)
      if not r.skip: self.present(r.rects)

method start*(self: AppImpl) =
  while self.running:
    let t0 = getTicks()
    let before = self.renderCount
    self.frame()
    if self.renderCount != before:
      # a frame was rasterised: pace to ~60 fps (animations are timestamp driven, so this costs no speed; without it a
      # software-presented window re-rasterised the whole screen 150+ times per second while anything animated)
      let spent = int(getTicks() - t0)
      delay(uint32(max(1, 16 - spent)))
    else:
      delay(4)
  self.exit()

method exit*(self: AppImpl) =
  self.running = false
  if not self.texture.isNil: destroyTexture(self.texture); self.texture = nil
  if not self.renderer.isNil: destroyRenderer(self.renderer); self.renderer = nil
  if not self.window.isNil: destroyWindow(self.window); self.window = nil
