## direction="vertical" picks the vertical variant of directional components (Haxe ComponentMacros)
import ../src/nimui/core/component
import ../src/nimui/runtime_component_builder
import ../src/nimui/backend/toolkit_init
applyCurrentTheme()
var failures = 0
proc check(name: string, ok: bool) =
  if ok: echo "PASS  ", name
  else:
    echo "FAIL  ", name
    inc failures
let root = fromString("""<hbox><scroll/><scroll direction="vertical"/><slider direction="vertical"/><progress direction="vertical"/><rule direction="vertical"/><scroll direction="horizontal"/></hbox>""")
let kids = root.childComponents
check "six children", kids.len == 6
check "default scroll is horizontal", kids[0].nodeName == "horizontalscroll"
check "vertical scroll", kids[1].nodeName == "verticalscroll"
check "vertical slider", kids[2].nodeName == "verticalslider"
check "vertical progress", kids[3].nodeName == "verticalprogress"
check "vertical rule", kids[4].nodeName == "verticalrule"
check "explicit horizontal", kids[5].nodeName == "horizontalscroll"
echo "failures: ", failures
