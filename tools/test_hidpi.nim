## HiDPI: UI scale applies to stylesheet px values, theme variables, XML sizes, inline styles and bitmaps;
## scale 1.0 must leave everything unchanged.
import std/strutils
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/runtime_component_builder
import ../src/nimui/components/image
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/screen_impl
import ../src/nimui/backend/component_impl
import ../src/nimui/styles/composite_style_sheet
var failures = 0
proc check(ok: bool, msg: string) =
  echo (if ok: "PASS  " else: "FAIL  "), msg
  if not ok: inc failures

# --- CSS px scaling (pure function)
setStyleScale(2.0)
check(scaleCssPx("a{width:10px;margin:-3px 1.5px}") == "a{width:20.0px;margin:-6.0px 3.0px}", "px values scale, incl. negative and fractional")
check(scaleCssPx("a{width:50%;color:#123456;z-index:3;background:url(img10px.png);font-size:1.2em}") == "a{width:50%;color:#123456;z-index:3;background:url(img10px.png);font-size:1.2em}", "percent, colours, unitless, urls, em are untouched")
check(scaledCssValue("12px") == "24.0px" and scaledCssValue("auto") == "auto", "single values")
check(px(5.0) == 10.0 and uiScale() == 2.0, "px()/uiScale()")
setStyleScale(1.0)
check(scaleCssPx("a{width:10px}") == "a{width:10px}", "scale 1.0 returns the css unchanged")

# --- component sizes at scale 1 and 2
proc measure(scale: float): (float, float, float, float) =
  setStyleScale(scale)
  applyCurrentTheme()
  let root = fromString("<vbox><image id=\"i\" resource=\"haxeui-core/styles/shared/option-blue.png\"/><box id=\"b\" width=\"100\" height=\"30\" style=\"padding:4px;\"/><button id=\"btn\" text=\"x\"/></vbox>")
  discard screen.instance().addComponent(root); settle(); settle(); settle()
  let im = findComponent[Image](root, "i")
  let b = findComponent[Component](root, "b")
  let bt = findComponent[Component](root, "btn")
  result = (im.width(), b.width(), b.height(), bt.height())
  discard screen.instance().removeComponent(root)
let (i1, bw1, bh1, btn1) = measure(1.0)
let (i2, bw2, bh2, btn2) = measure(2.0)
check(i2 == i1 * 2.0, "bitmap natural size follows the scale (" & $i1 & " -> " & $i2 & ")")
check(bw2 == bw1 * 2.0 and bh2 == bh1 * 2.0, "XML width/height follow the scale (" & $bw1 & "x" & $bh1 & " -> " & $bw2 & "x" & $bh2 & ")")
check(abs(btn2 - btn1 * 2.0) <= 2.0, "theme-styled button height follows the scale (" & $btn1 & " -> " & $btn2 & ")")
setStyleScale(1.0)
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
