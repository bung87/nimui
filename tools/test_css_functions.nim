## css functions (lookup, rgb, min/max, lighten) are registered and used when styles are applied
import std/options
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/components/[button, image, canvas]
import ../src/nimui/styles/style_lookup_map
import ../src/nimui/util/variant
import ../src/nimui/runtime_component_builder
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/screen_impl
applyCurrentTheme()
var failures = 0
proc check(name: string, ok: bool) =
  if ok: echo "PASS  ", name
  else:
    echo "FAIL  ", name
    inc failures
let scr = screen.instance()
scr.width = 400; scr.height = 300
let cv = newCanvas()
cv.width = 20; cv.height = 20
style_lookup_map.instance().set("x", toVariant(ComponentRoot(cv)))
let root = fromString("""<vbox><style>
#b { icon: lookup("x"); }
#r { background-color: rgb(255, 0, 0); }
#l { background-color: lighten(#000000, 50); }
</style><button id="b" text="t" iconPosition="top"/><box id="r" width="20" height="20"/><box id="l" width="20" height="20"/></vbox>""")
discard scr.addComponent(root)
settle()
check "lookup() icon applied", not findComponent[Image](findComponent[Button](root, "b"), "button-icon").isNil
let r = findComponent[Component](root, "r")
check "rgb() colour", r.style.backgroundColor == some(0xff0000)
let l = findComponent[Component](root, "l")
check "lighten() colour", l.style.backgroundColor.isSome and l.style.backgroundColor.get() != 0
echo "failures: ", failures
