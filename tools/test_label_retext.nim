import std/[os, strutils]
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/components/label
import ../src/nimui/containers/vbox
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/screen_impl
applyCurrentTheme()
let scr = screen.instance()
scr.width = 400; scr.height = 200
let v = newVBox()
v.width = 400
let l = newLabel("Section Header")
discard v.addComponent(l)
discard scr.addComponent(v)
settle()
echo "before ", l.width, "x", l.height, " auto=", l.autoWidth
l.text = "Horizontal Box + Item Renderer + Data Source"
settle()
echo "after ", l.width, "x", l.height, " auto=", l.autoWidth
var failures = 0
if l.height > 20:
  echo "FAIL label wrapped after retext"
  inc failures
if l.width < 200:
  echo "FAIL label width stale: ", l.width
  inc failures
echo "failures: ", failures
