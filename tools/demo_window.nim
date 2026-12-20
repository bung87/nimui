import std/options
import ../src/nimui/sdl3
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/components/button
import ../src/nimui/components/label
import ../src/nimui/backend/app_impl
import ../src/nimui/styles/style

let app = newAppImpl()
app.options.width = 320; app.options.height = 160
app.options.title = "nimui window demo"
app.init(proc() =
  let red = newComponent()
  red.customStyle = newStyle()
  red.customStyle.backgroundColor = some(0xFF0000)
  red.width = 60; red.height = 40; red.left = 10; red.top = 10
  discard screen.instance().addComponent(red)
  let blue = newComponent()
  blue.customStyle = newStyle()
  blue.customStyle.backgroundColor = some(0x0000FF)
  blue.width = 60; blue.height = 40; blue.left = 80; blue.top = 10
  discard screen.instance().addComponent(blue)
  let b = newButton("Window demo"); b.left = 10; b.top = 70
  discard screen.instance().addComponent(b))
for _ in 0 ..< 400:
  app.frame(); delay(10)
app.exit()
