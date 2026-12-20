## ids on tab pages that were never selected must resolve (Haxe: macro generated id fields)
import ../src/nimui/core/component
import ../src/nimui/containers/tab_view
import ../src/nimui/components/label
import ../src/nimui/runtime_component_builder
import ../src/nimui/backend/toolkit_init
applyCurrentTheme()
var failures = 0
proc check(name: string, ok: bool) =
  if ok: echo "PASS  ", name
  else:
    echo "FAIL  ", name
    inc failures
let tv = fromString("""<tabview id="tv"><box text="One"><label id="l1" text="a"/></box><box text="Two"><vbox><label id="l2" text="b"/></vbox></box></tabview>""")
check "page 1 id", not findComponent[Label](tv, "l1").isNil
check "unselected page id", not findComponent[Label](tv, "l2").isNil
check "unknown id stays nil", findComponent[Label](tv, "nope").isNil
echo "failures: ", failures
