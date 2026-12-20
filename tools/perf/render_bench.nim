## steady-state render cost: renders the same busy screen N times (full redraw) and reports ms/frame.
## usage: render_bench <file.xml> [frames=60] [width=1100] [height=720]
import std/[os, strutils, monotimes, times]
import pixie
import ../../src/nimui/core/component
import ../../src/nimui/core/screen
import ../../src/nimui/runtime_component_builder
import ../../src/nimui/backend/toolkit_init
import ../../src/nimui/backend/screen_impl
let args = commandLineParams()
let frames = if args.len > 1: parseInt(args[1]) else: 60
let w = if args.len > 2: parseInt(args[2]) else: 1100
let h = if args.len > 3: parseInt(args[3]) else: 720
applyCurrentTheme()
let scr = screen.instance()
scr.width = float(w); scr.height = float(h)
let root = fromString(readFile(args[0]))
discard scr.addComponent(root)
settle()
let img = newImage(w, h)
renderScreen(img)                       # warm up (first frame creates caches)
let t0 = getMonoTime()
for i in 0 ..< frames: renderScreen(img)
let ms = (getMonoTime() - t0).inMicroseconds.float / 1000.0 / frames.float
echo args[0].extractFilename, ": ", ms.formatFloat(ffDecimal, 2), " ms/frame (", frames, " frames, ", w, "x", h, ")"
