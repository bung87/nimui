import std/[os, strutils]
import ../src/ui/core/component
import ../src/ui/core/screen
import ../src/ui/components/label
import ../src/ui/containers/vbox
import ../src/ui/backend/toolkit_init
import ../src/ui/backend/screen_impl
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
