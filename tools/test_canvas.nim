## Canvas: draw commands from code and from XML <data>, image command, clear
import std/[os, options]
import pixie except Image
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/runtime_component_builder
import ../src/nimui/components/canvas
import ../src/nimui/util/color as ucol2 except fromString
from ../src/nimui/util/color import nil
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/screen_impl
import ../src/nimui/backend/component_impl
var failures = 0
proc check(n: string, ok: bool, info = "") =
  if not ok: inc failures; echo "FAIL  ", n, "  ", info
  else: echo "ok    ", n
applyCurrentTheme()
let scr = screen.instance()
scr.width = 400; scr.height = 160
let root = fromString("""<hbox style="spacing:10px">
<canvas id="c1" width="120" height="120"><data>
  <item id="fillStyle" color="#3366cc"/><item id="rectangle" x="10" y="10" width="50" height="40"/>
  <item id="strokeStyle" color="#cc3333" thickness="3"/><item id="moveTo" x="5" y="110"/><item id="lineTo" x="110" y="60"/>
  <item id="fill-style" color="#33aa55"/><item id="circle" x="85" y="30" radius="12"/>
</data></canvas>
<canvas id="c2" width="120" height="120"/>
</hbox>""")
discard scr.addComponent(root)
for _ in 0 ..< 3: settle()
let c1 = findComponent[Canvas](root, "c1")
let c2 = findComponent[Canvas](root, "c2")
check "data source produced commands", c1.graphics.drawCommands.len == 7, $c1.graphics.drawCommands.len
c2.graphics.fillStyle(color.fromString("#ffaa00"), 1.0)
c2.graphics.rectangle(20, 20, 40, 40)
c2.graphics.image(toVariant("haxeui-core/styles/shared/check-blue.png"), 70, 70, 32, 32)
c2.graphics.clear()
check "clear resets commands", c2.graphics.drawCommands.len == 1
c2.graphics.fillStyle(color.fromString("#ffaa00"), 1.0)
c2.graphics.rectangle(20, 20, 40, 40)
c2.graphics.image(toVariant("haxeui-core/styles/shared/down-arrow-blue.png"), 70, 70, 32, 32)
for _ in 0 ..< 2: settle()
let img = newImage(400, 160)
renderScreen(img)
img.writeFile(paramStr(1))
proc px(x, y: int): (int, int, int) =
  let c = img.data[y * 400 + x]; (int(c.r), int(c.g), int(c.b))
let (x1, y1) = c1.screenXY()
let (x2, y2) = c2.screenXY()
check "blue rect filled", px(int(x1) + 30, int(y1) + 30) == (51, 102, 204), $px(int(x1) + 30, int(y1) + 30)
check "green circle filled", px(int(x1) + 85, int(y1) + 30)[1] > 150
check "orange rect on canvas 2", px(int(x2) + 40, int(y2) + 40) == (255, 170, 0), $px(int(x2) + 40, int(y2) + 40)
echo "failures: ", failures
