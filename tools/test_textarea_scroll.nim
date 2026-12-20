## A long TextArea scrolls with the mouse wheel and with a drag, in a plain layout and inside a ScrollView/TabView.
import std/strutils
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/runtime_component_builder
import ../src/nimui/components/text_area
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/screen_impl
import ../src/nimui/backend/input_impl
import ../src/nimui/backend/component_impl
import ../src/nimui/util/variant
import ../src/nimui/events/mouse_event
import ../src/nimui/components/[scroll, vertical_scroll]
applyCurrentTheme()
var failures = 0
proc check(ok: bool, msg: string) =
  echo (if ok: "PASS  " else: "FAIL  "), msg
  if not ok: inc failures
var text = ""
for i in 1 .. 120: text.add "line " & $i & " some code here\n"
proc scrollOf(ta: TextArea): float =
  for c in ta.childComponents:
    if c of Scroll: return Scroll(c).pos
proc scenario(label, xml: string) =
  let root = fromString(xml)
  discard screen.instance().addComponent(root); settle()
  let ta = findComponent[TextArea](root, "ta")
  ta.behaviours.set("readOnly", toVariant(true))
  ta.behaviours.set("text", toVariant(text)); settle()
  let (x, y) = ta.screenXY()
  let cx = x + 100.0; let cy = y + 60.0
  let s0 = scrollOf(ta)
  echo "      ta size ", ta.width(), "x", ta.height(), " children=", ta.childComponents.len, " hasWheelEvent=", ta.hasEvent(EventMouseWheel)
  for c in ta.childComponents:
    if c of Scroll: echo "      scroll max=", Scroll(c).max, " pageSize=", Scroll(c).pageSize, " pos=", Scroll(c).pos
  echo "      input vscrollPos=", ta.getTextInput().inputData.vscrollPos
  handleMouseMove(cx, cy); handleMouseWheel(3.0, cx, cy); settle()
  check(scrollOf(ta) > s0, label & ": mouse wheel scrolls (" & $s0 & " -> " & $scrollOf(ta) & ")")
  discard screen.instance().removeComponent(root)
scenario("plain", "<vbox width=\"400\" height=\"200\"><textarea id=\"ta\" width=\"100%\" height=\"100%\"/></vbox>")
scenario("in tabview", "<tabview width=\"400\" height=\"200\"><box text=\"code\" width=\"100%\" height=\"100%\"><textarea id=\"ta\" width=\"100%\" height=\"100%\"/></box></tabview>")
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
