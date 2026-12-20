## usage: render_xml <file.xml> <out.png> [width] [height] [state-script]
import std/[os, strutils]
import pixie
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/runtime_component_builder
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/screen_impl
import ../src/nimui/styles/composite_style_sheet

let args = commandLineParams()
let xml = readFile(args[0])
let w = if args.len > 2: parseInt(args[2]) else: 640
let h = if args.len > 3: parseInt(args[3]) else: 480
# NIMUI_SCALE=2 renders at UI scale 2 (HiDPI): CSS px, theme variables, XML sizes and bitmaps scale
if getEnv("NIMUI_SCALE").len > 0: setStyleScale(parseFloat(getEnv("NIMUI_SCALE")))
applyCurrentTheme()
let scr = screen.instance()
scr.width = float(w); scr.height = float(h)
let root = fromString(xml)
if root.isNil:
  echo "failed to build component tree"; quit(1)
discard scr.addComponent(root)
settle()
let img = newImage(w, h)
renderScreen(img)
img.writeFile(args[1])
proc dump(c: Component, depth: int) =
  if depth > getEnv("DUMP_DEPTH", "2").parseInt: return
  echo "  ".repeat(depth), c.nodeName, " id=", c.id, " ", c.left, ",", c.top, " ", c.width(), "x", c.height()
  for ch in c.childComponents: dump(ch, depth + 1)
dump(root, 0)
