## SDL3 platform: window, event loop, presenting the renderer's raster frame, cursors, clipboard,
## native file dialogs and text-input hooks. Knows nothing about *how* the frame is drawn.

import std/[options, os]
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

import ../../../../sdl3
import ../../text_input_hooks
import ../../file_dialog_hooks
import std/tables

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

proc present(self: AppImpl) =
  if self.texture.isNil: return
  let img = self.screenImage
  discard updateTexture(self.texture, nil, cast[ptr UncheckedArray[uint8]](img.data[0].addr), cint(img.width * 4))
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
  self.window = createWindow(titleStr.cstring, winW, winH, WINDOW_RESIZABLE)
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
  scr.width = float(winW); scr.height = float(winH)
  self.recreateTexture(int(winW), int(winH))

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

  applyCurrentTheme()
  self.running = true
  onReady()

proc handleSdlEvent(self: AppImpl, event: var Event) =
  case event.type
  of EVENT_QUIT, EVENT_WINDOW_CLOSE_REQUESTED:
    self.running = false
  of EVENT_MOUSE_MOTION:
    handleMouseMove(event.motion.x, event.motion.y)
  of EVENT_MOUSE_BUTTON_DOWN, EVENT_MOUSE_BUTTON_UP:
    let b = event.button
    let kha = case b.button
      of 1: mouseLeft
      of 3: mouseRight
      else: mouseMiddle
    handleMouseButton(b.down, kha, b.x, b.y)
  of EVENT_MOUSE_WHEEL:
    let w = event.wheel
    handleMouseWheel(-w.y, w.mouse_x, w.mouse_y)
  of EVENT_KEY_DOWN, EVENT_KEY_UP:
    let k = event.key
    let md = uint32(k.`mod`)
    ctrlDown = (md and 0x00C0'u32) != 0
    shiftDown = (md and 0x0003'u32) != 0
    altDown = (md and 0x0300'u32) != 0
    if not (k.repeat and false):
      handleKey(k.down, mapKey(uint32(k.key), int(k.scancode)))
  of EVENT_TEXT_INPUT:
    if not event.text.text.isNil: handleTextInput($event.text.text)
  of EVENT_WINDOW_RESIZED, EVENT_WINDOW_PIXEL_SIZE_CHANGED:
    self.onResize()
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
    self.forceRender = false
    inc self.renderCount
    if gFrameStats:
      let t0 = epochTime()
      renderFrame(self.screenImage, self.backgroundColor)
      let t1 = epochTime()
      self.present()
      let t2 = epochTime()
      self.statRaster += (t1 - t0) * 1000; self.statPresent += (t2 - t1) * 1000; inc self.statFrames
      if self.statStart == 0: self.statStart = t0
      if t2 - self.statStart >= 2.0:
        echo "frames/s ", float(self.statFrames) / (t2 - self.statStart), "  raster ms/frame ", self.statRaster / float(self.statFrames), "  present ms/frame ", self.statPresent / float(self.statFrames)
        self.statRaster = 0; self.statPresent = 0; self.statFrames = 0; self.statStart = t2
    else:
      renderFrame(self.screenImage, self.backgroundColor)
      self.present()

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
