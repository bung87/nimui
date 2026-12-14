## Sprite atlas animation player advancing clipped background texture coordinates.

import std/[json, strutils, math, times, options]
import ../core/component
export component
import ../containers/box
import ../toolkit_assets
import ../call_later
import ../util/variant
import ../events/ui_event
export box

type
  AtlasFrame* = object
    x*, y*, w*, h*: float

  AtlasPlayer* = ref object of Box
    animationDirection*: string
    autoPlay*: bool
    targetFrameRateVal*: int
    isPlaying*: bool
    frames*: seq[AtlasFrame]
    currentFrameIndex*: int
    frameIntervalMs*: float
    nextFrameMs*: float
    resourceVal*: Variant
    atlasVal*: string
    bounceForward*: bool

proc newAtlasPlayer*(): AtlasPlayer

# --- forward declarations (auto) ---
proc showFrame*(self: AtlasPlayer, index: int)
proc nextFrame*(self: AtlasPlayer)
proc prevFrame*(self: AtlasPlayer)
proc onFrameTick(self: AtlasPlayer)
proc play*(self: AtlasPlayer)
proc stop*(self: AtlasPlayer)
proc checkAtlas*(self: AtlasPlayer)
proc resource*(self: AtlasPlayer): Variant {.inline.}
proc `resource=`*(self: AtlasPlayer, res: Variant)
proc atlas*(self: AtlasPlayer): string {.inline.}
proc `atlas=`*(self: AtlasPlayer, path: string)
proc showFrame*(self: AtlasPlayer, index: int) =
  if index < 0 or index >= self.frames.len or self.currentFrameIndex == index:
    return
  self.currentFrameIndex = index
  let f = self.frames[index]

  self.customStyle.backgroundImageClipLeft = some(f.x)
  self.customStyle.backgroundImageClipTop = some(f.y)
  self.customStyle.backgroundImageClipRight = some(f.x + f.w)
  self.customStyle.backgroundImageClipBottom = some(f.y + f.h)
  self.invalidateComponentStyle()

proc nextFrame*(self: AtlasPlayer) =
  var nextIdx = self.currentFrameIndex + 1
  if nextIdx >= self.frames.len:
    nextIdx = 0
  self.showFrame(nextIdx)

proc prevFrame*(self: AtlasPlayer) =
  var nextIdx = self.currentFrameIndex - 1
  if nextIdx < 0:
    nextIdx = self.frames.len - 1
  self.showFrame(nextIdx)

proc boundFrame*(self: AtlasPlayer) =
  if self.bounceForward:
    var n = self.currentFrameIndex + 1
    if n >= self.frames.len:
      n = self.frames.len - 1
      self.bounceForward = false
    self.showFrame(n)
  else:
    var n = self.currentFrameIndex - 1
    if n < 0:
      n = 0
      self.bounceForward = true
    self.showFrame(n)

proc onFrameTick(self: AtlasPlayer) =
  if not self.isPlaying: return
  let nowMs = epochTime() * 1000.0
  if nowMs >= self.nextFrameMs:
    self.nextFrameMs = nowMs + self.frameIntervalMs
    case self.animationDirection
    of "reverse": self.prevFrame()
    of "bounce": self.boundFrame()
    else: self.nextFrame()
  callLater(proc() = self.onFrameTick())

proc play*(self: AtlasPlayer) =
  if self.isPlaying or self.frames.len <= 1: return
  self.isPlaying = true
  self.currentFrameIndex = -1
  self.showFrame(0)
  self.frameIntervalMs = 1000.0 / float(self.targetFrameRateVal)
  self.nextFrameMs = (epochTime() * 1000.0) + self.frameIntervalMs
  callLater(proc() = self.onFrameTick())

proc stop*(self: AtlasPlayer) =
  self.isPlaying = false

proc checkAtlas*(self: AtlasPlayer) =
  if self.resourceVal.isNull or self.atlasVal.len == 0:
    return

  let rawJson = toolkit_assets.instance().getText(self.atlasVal)
  if rawJson.len == 0: return

  try:
    let parsed = parseJson(rawJson)
    self.frames.setLen(0)
    for f in parsed["frames"]:
      let r = f["frame"]
      self.frames.add(AtlasFrame(
        x: r["x"].getFloat(),
        y: r["y"].getFloat(),
        w: r["w"].getFloat(),
        h: r["h"].getFloat()
      ))
    self.showFrame(0)
    self.customStyle.backgroundImage = self.resourceVal
    self.customStyle.backgroundImageRepeat = some("stretch")
    self.invalidateComponentStyle()
    if self.autoPlay and not self.hidden:
      self.play()
  except Exception: discard

proc newAtlasPlayer*(): AtlasPlayer =
  result = AtlasPlayer(
    animationDirection: "forward",
    autoPlay: true,
    targetFrameRateVal: 60,
    isPlaying: false,
    frames: @[],
    currentFrameIndex: -1,
    frameIntervalMs: 1000.0 / 60.0,
    nextFrameMs: 0.0,
    resourceVal: newVariant(),
    atlasVal: "",
    bounceForward: true
  )
  result.initComponent("AtlasPlayer", "Box")
  result.addTypeClasses("AtlasPlayer", "Box")
  Box(result).registerBoxBehaviours()
  let selfRef = result
  result.registerEvent(EventHidden, proc(e: UIEvent) =
    if not selfRef.resourceVal.isNull and selfRef.atlasVal.len > 0: selfRef.stop())
  result.registerEvent(EventShown, proc(e: UIEvent) =
    if not selfRef.resourceVal.isNull and selfRef.atlasVal.len > 0 and selfRef.autoPlay: selfRef.play())

proc targetFrameRate*(self: AtlasPlayer): int {.inline.} = self.targetFrameRateVal
proc `targetFrameRate=`*(self: AtlasPlayer, value: int) =
  self.targetFrameRateVal = max(1, value)
  self.frameIntervalMs = 1000.0 / float(self.targetFrameRateVal)

proc resource*(self: AtlasPlayer): Variant {.inline.} = self.resourceVal
proc `resource=`*(self: AtlasPlayer, res: Variant) =
  self.resourceVal = res
  self.checkAtlas()

proc atlas*(self: AtlasPlayer): string {.inline.} = self.atlasVal
proc `atlas=`*(self: AtlasPlayer, path: string) =
  self.atlasVal = path
  self.checkAtlas()
