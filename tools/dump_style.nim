## usage: dump_style <file.xml> [maxDepth]  -- prints geometry + key computed style per component
import std/[os, strutils, options]
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/runtime_component_builder
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/screen_impl
import ../src/nimui/styles/style
import ../src/nimui/filters/drop_shadow
import ../src/nimui/util/variant

let args = commandLineParams()
applyCurrentTheme()
let scr = screen.instance()
scr.width = 420; scr.height = 330
let root = fromString(readFile(args[0]))
discard scr.addComponent(root)
settle()
let maxD = if args.len > 1: parseInt(args[1]) else: 4
proc o(x: Option[int]): string = (if x.isSome: "#" & toHex(x.get(), 6) else: "-")
proc o(x: Option[float]): string = (if x.isSome: $x.get() else: "-")
proc dump(c: Component, d: int) =
  if d > maxD: return
  let s = c.style
  var line = "  ".repeat(d) & c.nodeName & "[" & c.className & "] id=" & c.id & " @" & $c.left & "," & $c.top & " " & $c.width() & "x" & $c.height()
  if not s.isNil:
    line &= " bg=" & o(s.backgroundColor) & "/" & o(s.backgroundColorEnd) & " bdr=" & o(s.borderSize) & "/" & o(s.borderColor) & " r=" & o(s.borderRadius) & " op=" & o(s.opacity) & " f=" & $s.filter.len & " icon=" & (if s.icon.isNull: "-" else: s.icon.toString()) & " imgDisp=" & $(not c.imageDisplay.isNil) & (if c.imageDisplay.isNil: "" else: "/buf=" & $(not c.imageDisplay.buffer.isNil))
  if not c.componentClipRect.isNil: line &= " clip=" & $c.componentClipRect.left & "," & $c.componentClipRect.top & "," & $c.componentClipRect.width & "x" & $c.componentClipRect.height
  if c.hidden: line &= " HIDDEN"
  echo line
  for ch in c.childComponents: dump(ch, d + 1)
dump(root, 0)
