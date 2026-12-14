## Headless CSS regression test: composite border/padding expansion + ColorPicker input style
import std/[strutils, options, tables]
import ../src/ui/styles/value
import ../src/ui/styles/elements/directive
import ../src/ui/core/component
import ../src/ui/core/screen
import ../src/ui/runtime_component_builder
import ../src/ui/backend/toolkit_init
import ../src/ui/backend/screen_impl
import ../src/ui/styles/style
import ../src/ui/styles/parser
import ../src/ui/styles/elements/rule_element

var failures = 0
proc check(n: string, ok: bool, info = "") =
  if not ok: inc failures; echo "FAIL  ", n, "  ", info
  else: echo "ok    ", n

applyCurrentTheme()
let sheet = newParser().parse(".a { border: none; border-bottom: 1px solid #d2d2d2; padding: 0px; padding-bottom: 2px; }")
let r = sheet.rules[0]
check "border none expands to sides", r.directives["border-top-size"].value.kind == vkNone
check "border-bottom keeps 1px", r.directives.hasKey("border-bottom-size") and r.directives["border-bottom-size"].value.kind == vkDimension
let scr = screen.instance()
scr.width = 300; scr.height = 270
let root = fromString("<color-picker/>")
discard scr.addComponent(root)
for _ in 0 ..< 3: settle()
let hue = findComponent[Component](root, "inputHue")
let s = hue.style
check "input top border 0", s.borderTopSize == some(0.0)
check "input left border 0", s.borderLeftSize == some(0.0)
check "input bottom border 1", s.borderBottomSize == some(1.0)
check "input width 25", hue.width() == 25.0, $hue.width()
check "input bottom colour set", s.borderBottomColor.isSome
echo "failures: ", failures
