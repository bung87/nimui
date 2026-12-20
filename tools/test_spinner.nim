## Spinner / AtlasPlayer: atlas loaded from module defaults, clip per frame, animation advances
import std/[os, options, times]
import pixie except Image
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/components/spinner
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/screen_impl
var failures = 0
proc check(n: string, ok: bool, info = "") =
  if not ok: inc failures; echo "FAIL  ", n, "  ", info
  else: echo "ok    ", n
applyCurrentTheme()
let s = newSpinner()
check "45 frames from default atlas", s.frames.len == 45, $s.frames.len
check "frame rate 45 from module.xml", s.targetFrameRate == 45, $s.targetFrameRate
check "default size = frame", s.width() == 64.0 and s.height() == 64.0
discard screen.instance().addComponent(s)
for _ in 0 ..< 3: settle()
check "clip = frame 0", s.style.backgroundImageClipLeft == some(0.0) and s.style.backgroundImageClipRight == some(64.0)
s.play()
let t0 = epochTime()
var seen: seq[int]
while epochTime() - t0 < 0.5:
  settle()
  if seen.len == 0 or seen[^1] != s.currentFrameIndex: seen.add s.currentFrameIndex
  sleep(5)
check "animation advances", seen.len >= 5, $seen
check "clip follows frame", s.style.backgroundImageClipLeft.isSome
s.stop()
let img = newImage(100, 80)
renderScreen(img)
img.writeFile(paramStr(1))
echo "failures: ", failures
