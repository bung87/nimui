## A slider inside a ScrollView whose content is taller than the view (so the scroll view is "active"):
## dragging from the knob / the track must drag the slider, not start a drag-scroll that disables the contents.
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/runtime_component_builder
import ../src/nimui/components/slider
import ../src/nimui/components/button
import ../src/nimui/containers/scroll_view
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/screen_impl
import ../src/nimui/backend/input_impl
import ../src/nimui/backend/component_impl
import ../src/nimui/events/mouse_event

applyCurrentTheme()
var failures = 0
proc check(ok: bool, msg: string) =
  echo (if ok: "PASS  " else: "FAIL  "), msg
  if not ok: inc failures

proc scenario(mode: string, label: string) =
  let xml = "<scrollview id=\"sv\" width=\"300\" height=\"150\" " & mode & ">" &
            "<vbox><hslider id=\"sl\" width=\"200\" min=\"0\" max=\"100\" pos=\"0\"/><box width=\"10\" height=\"500\"/></vbox></scrollview>"
  let root = fromString(xml)
  discard screen.instance().addComponent(root)
  settle()
  let sl = Slider(findComponent[Component](root, "sl"))
  let th = findComponent[Button](sl, "end-thumb")
  let (tx, ty) = th.screenXY()
  # drag from the knob centre
  handleMouseMove(tx + th.width() / 2, ty + th.height() / 2)
  handleMouseButton(true, 0, tx + th.width() / 2, ty + th.height() / 2)
  for i in 1 .. 10: handleMouseMove(tx + th.width() / 2 + 8.0 * float(i), ty + th.height() / 2)
  handleMouseButton(false, 0, tx + th.width() / 2 + 80.0, ty + th.height() / 2)
  settle()
  check(sl.pos > 30.0, label & ": drag from the knob moves the slider (pos " & $sl.pos & ")")
  # tap + drag on the track
  sl.pos = 0.0; settle()
  handleMouseMove(tx + 60.0, ty + th.height() / 2)
  handleMouseButton(true, 0, tx + 60.0, ty + th.height() / 2)
  for i in 1 .. 5: handleMouseMove(tx + 60.0 + 10.0 * float(i), ty + th.height() / 2)
  handleMouseButton(false, 0, tx + 110.0, ty + th.height() / 2)
  settle()
  check(sl.pos > 40.0, label & ": drag that starts on the track follows the pointer (pos " & $sl.pos & ")")
  # the scroll view still scrolls when dragged on an empty area
  let sv = ScrollView(root)
  let y0 = sv.vscrollPos
  handleMouseMove(tx + 250.0, ty + 100.0)
  handleMouseButton(true, 0, tx + 250.0, ty + 100.0)
  for i in 1 .. 10: handleMouseMove(tx + 250.0, ty + 100.0 - 6.0 * float(i))
  handleMouseButton(false, 0, tx + 250.0, ty + 40.0)
  settle()
  check(sv.vscrollPos > y0, label & ": dragging empty content still scrolls (" & $y0 & " -> " & $sv.vscrollPos & ")")
  discard screen.instance().removeComponent(root)

scenario("", "default scroll mode")
scenario("scrollMode=\"inertial\"", "inertial")
scenario("scrollMode=\"hybrid\"", "hybrid")
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
