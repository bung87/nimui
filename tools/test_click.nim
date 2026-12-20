import pixie
import ../src/nimui/sdl3
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/components/button
import ../src/nimui/components/label
import ../src/nimui/containers/box
import ../src/nimui/backend/app_impl
import ../src/nimui/backend/input_impl
import ../src/nimui/backend/component_impl

proc injectMotion(x, y: float) =
  var e: sdl3.Event
  e.motion.`type` = EVENT_MOUSE_MOTION
  e.motion.x = x; e.motion.y = y
  discard pushEvent(e)

proc injectButton(down: bool, x, y: float) =
  var e: sdl3.Event
  e.button.`type` = if down: EVENT_MOUSE_BUTTON_DOWN else: EVENT_MOUSE_BUTTON_UP
  e.button.button = 1
  e.button.down = down
  e.button.x = x; e.button.y = y
  discard pushEvent(e)

let app = newAppImpl()
app.options.width = 320; app.options.height = 160
app.options.title = "nimui click test"
var counter = 0
var lbl: Label
var btn: Button
app.init(proc() =
  lbl = newLabel("Clicks: 0")
  lbl.left = 20; lbl.top = 20
  btn = newButton("Click me")
  btn.left = 20; btn.top = 60
  btn.onClick = proc(e: MouseEvent) =
    inc counter
    lbl.text = "Clicks: " & $counter
  discard screen.instance().addComponent(lbl)
  discard screen.instance().addComponent(btn))

proc frames(n: int) =
  for _ in 0 ..< n: app.frame(); delay(10)

frames(5)
app.screenImage.writeFile("/tmp/click_0_idle.png")
let (bx, by) = btn.screenXY()
let cx = bx + btn.width() / 2
let cy = by + btn.height() / 2
echo "button at ", bx, ",", by, " size ", btn.width(), "x", btn.height()

injectMotion(cx, cy); frames(3)
echo "hover class: ", btn.hasClass(":hover")
app.screenImage.writeFile("/tmp/click_1_hover.png")
injectButton(true, cx, cy); frames(3)
echo "down class: ", btn.hasClass(":down")
app.screenImage.writeFile("/tmp/click_2_down.png")
injectButton(false, cx, cy); frames(3)
echo "after click: counter=", counter, " label='", lbl.text, "' down: ", btn.hasClass(":down")
app.screenImage.writeFile("/tmp/click_3_after.png")
injectMotion(300, 140); frames(3)
echo "hover after leaving: ", btn.hasClass(":hover")
# a click outside must not count
injectButton(true, 300, 140); injectButton(false, 300, 140); frames(3)
echo "click outside: counter=", counter
# second real click
injectMotion(cx, cy); injectButton(true, cx, cy); frames(2); injectButton(false, cx, cy); frames(3)
echo "second click: counter=", counter, " label='", lbl.text, "'"
app.exit()
