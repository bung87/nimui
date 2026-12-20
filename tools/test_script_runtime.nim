## inline scripts: onchange/onclick handlers, <script> functions, ${...} bindings, dynamic properties
import std/[options, strutils]
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/events/ui_event
import ../src/nimui/events/mouse_event
import ../src/nimui/runtime_component_builder
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/screen_impl
import ../src/nimui/components/slider
import ../src/nimui/components/label
import ../src/nimui/components/button
import ../src/nimui/components/check_box
import ../src/nimui/scripting/script_runtime
import ../src/nimui/util/variant
applyCurrentTheme()
let scr = screen.instance()
scr.width = 500; scr.height = 400
var failures = 0
proc check(ok: bool, name: string, info = "") =
  if ok: echo "ok    ", name
  else: echo "FAIL  ", name, "  ", info; inc failures
proc sett() =
  for _ in 0 ..< 6: settle()
var logged: seq[string]
registerScriptFunction("util.Logger.log", proc(a: seq[Variant]): Variant = logged.add a[0].toString(); newVariant())

let root = fromString("""<vbox>
  <slider id="s" pos="40" onchange="lbl.text = 'v=' + this.pos; box1.width = this.value"/>
  <label id="lbl" text="x"/>
  <box id="box1" width="10" height="10"/>
  <checkbox id="cb" text="dis" onchange="b1.disabled = b2.disabled = this.selected"/>
  <button id="b1" text="one"/>
  <button id="b2" text="two"/>
  <button id="log" text="log" onclick="util.Logger.log(this.text + ' clicked ' + event.target.id)"/>
  <button id="fn" text="fn" onclick="lbl.text = twice(21) + '!'; hide2.hidden = true"/>
  <label id="hide2" text="to hide"/>
  <label id="bound" text="${s.pos}"/>
  <script>function twice(v) { return v * 2; }</script>
</vbox>""")
discard scr.addComponent(root); sett()
proc find(id: string): Component = findComponent[Component](root, id, recursive = true)
let s = Slider(find("s"))

check(find("bound").text == "40" or find("bound").text == "40.0", "binding ${s.pos} gives its initial value", find("bound").text)
s.pos = 70.0
s.dispatch(newUIEvent(EventChange)); sett()
check(find("lbl").text.startsWith("v=70"), "onchange sets a label from this.pos", find("lbl").text)
check(abs(find("box1").width() - 70.0) < 0.6, "assignment to another component's width", $find("box1").width())
check(find("bound").text.startsWith("70"), "binding re-evaluates when the slider changes", find("bound").text)

let cb = CheckBox(find("cb"))
cb.selected = true
cb.dispatch(newUIEvent(EventChange)); sett()
check(find("b1").disabled and find("b2").disabled, "chained assignment disables both buttons")
cb.selected = false
cb.dispatch(newUIEvent(EventChange)); sett()
check(not find("b1").disabled and not find("b2").disabled, "...and enables them again")

find("log").dispatch(newMouseEvent(EventClick)); sett()
check(logged == @["log clicked log"], "static function + this.text + event.target.id", $logged)

find("fn").dispatch(newMouseEvent(EventClick)); sett()
check(find("lbl").text == "42!" or find("lbl").text == "42.0!", "<script> function called from a handler", find("lbl").text)
check(find("hide2").hidden, "hidden = true through a script")
echo "failures: ", failures
