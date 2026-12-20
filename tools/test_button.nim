import pixie
import ../src/nimui/toolkit
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/components/button
import ../src/nimui/containers/box
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/component_impl

applyCurrentTheme()
let img = newImage(360, 120)
img.fill(rgba(255, 255, 255, 255))

let b1 = newButton("Normal"); b1.left = 20; b1.top = 20
let b2 = newButton("Hover"); b2.left = 130; b2.top = 20; b2.addClass(":hover")
let b3 = newButton("Down"); b3.left = 230; b3.top = 20; b3.addClass(":hover"); b3.addClass(":down")
let b4 = newButton("Disabled"); b4.left = 20; b4.top = 70; b4.disabled = true
for b in [b1, b2, b3, b4]:
  discard screen.instance().addComponent(b)
  b.syncComponentValidation()
  echo b.text, ": ", b.width(), "x", b.height()
  renderTo(b, img)
img.writeFile("/tmp/button.png")
img.magnifyBy2(1).writeFile("/tmp/button2x.png")
