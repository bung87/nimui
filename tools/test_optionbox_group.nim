## Option box groups: selecting another option must deselect the previous one AND remove its dot image
## (the Image layout used to re-create the image display that validateData had just removed).
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/runtime_component_builder
import ../src/nimui/components/option_box
import ../src/nimui/components/image
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/screen_impl
import ../src/nimui/backend/input_impl
import ../src/nimui/backend/component_impl
applyCurrentTheme()
var failures = 0
proc check(ok: bool, msg: string) =
  echo (if ok: "PASS  " else: "FAIL  "), msg
  if not ok: inc failures
let root = fromString("<vbox><optionbox id=\"a\" text=\"A\" componentGroup=\"g\"/><optionbox id=\"b\" text=\"B\" componentGroup=\"g\"/><optionbox id=\"c\" text=\"C\" componentGroup=\"g\"/></vbox>")
discard screen.instance().addComponent(root); settle()
proc ob(id: string): OptionBox = OptionBox(findComponent[Component](root, id))
proc icon(id: string): Image = Image(findComponent[Component](ob(id), "optionbox-icon"))
proc click(id: string) =
  let (x, y) = ob(id).screenXY()
  handleMouseMove(x + 5, y + 5); handleMouseButton(true, 0, x + 5, y + 5); handleMouseButton(false, 0, x + 5, y + 5); settle()
click("b")
check(ob("b").selected and not ob("a").selected and not ob("c").selected, "click b selects only b")
check(icon("b").hasImageDisplay(), "selected option shows its dot")
click("c")
check(ob("c").selected and not ob("b").selected, "click c deselects b")
check(not icon("b").hasImageDisplay(), "deselected option's dot image display is gone (not re-created by the layout)")
check(icon("c").hasImageDisplay(), "newly selected option shows its dot")
click("a"); click("b")
check(ob("b").selected and not ob("a").selected and not ob("c").selected, "a longer sequence stays exclusive")
check(not icon("a").hasImageDisplay() and not icon("c").hasImageDisplay(), "only the selected option has a dot")
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
