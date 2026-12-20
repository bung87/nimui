## Copyright (c) 2026 Ghazali - MIT License (see LICENSE).
## Smallest nimui app. The same source builds for both backends:
##   native:   nim c -d:release -r examples/hello/hello.nim        (needs libSDL3, see docs/USAGE.md)
##   browser:  nim js -d:release -o:hello.js examples/hello/hello.nim   (load hello.js from an HTML page)
import ../../src/nimui/core/component
import ../../src/nimui/core/screen
import ../../src/nimui/events/mouse_event
import ../../src/nimui/runtime_component_builder
import ../../src/nimui/backend/toolkit_init
import ../../src/nimui/backend/app_impl
import ../../src/nimui/components/label
import ../../src/nimui/components/button

const layout = """
<vbox padding="16" style="spacing:10px;">
  <label id="msg" text="Hello from nimui" style="font-size:20px;"/>
  <hbox style="spacing:8px;">
    <button id="inc" text="Click me"/>
    <checkbox text="A checkbox"/>
  </hbox>
  <slider width="240" pos="30"/>
</vbox>
"""

let app = newAppImpl()
app.options.title = "nimui hello"
app.options.width = 360; app.options.height = 200
app.init(proc() =
  let root = fromString(layout)
  discard screen.instance().addComponent(root)
  var clicks = 0
  let msg = findComponent[Label](root, "msg")
  findComponent[Button](root, "inc").registerEvent(EventClick, proc(e: MouseEvent) =
    inc clicks
    msg.text = "Clicked " & $clicks & " time(s)"))
app.start()
