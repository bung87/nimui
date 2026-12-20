## Browser demo for the DOM backend:  nim js -d:release -o:web/demo.js tools/js_demo.nim
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/runtime_component_builder
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/app_impl
import ../src/nimui/tooltips/tooltip_manager

const ui = """
<vbox padding="12" style="spacing:10px;">
  <label text="nimui on the DOM backend" style="font-size:20px;font-bold:true;"/>
  <hbox style="spacing:8px;">
    <button text="Button"/>
    <button text="Toggle" toggle="true"/>
    <checkbox text="Checkbox"/>
    <switch/>
  </hbox>
  <hbox style="spacing:8px;">
    <textfield text="Edit me" width="140"/>
    <dropdown text="Pick" width="100"><data><item text="One"/><item text="Two"/></data></dropdown>
    <numberstepper pos="3"/>
  </hbox>
  <slider width="260" pos="40"/>
  <progress width="260" pos="60"/>
  <tableview width="320" height="120">
    <header><column id="name" text="Name" width="140"/><column id="age" text="Age" width="80"/></header>
    <data><item name="Ann" age="31"/><item name="Bob" age="27"/><item name="Cyd" age="45"/></data>
  </tableview>
</vbox>
"""

proc pageXml(): string =
  ## a page can provide its own UI as window.nimuiXml (used by the test harness)
  var x: cstring = ""
  {.emit: "if (typeof window.nimuiXml === 'string') `x` = window.nimuiXml;".}
  $x

let app = newAppImpl()
app.options.width = 0
app.init(proc() =
  discard tooltip_manager.instance()
  let custom = pageXml()
  let root = fromString(if custom.len > 0: custom else: ui)
  discard screen.instance().addComponent(root))
app.start()
