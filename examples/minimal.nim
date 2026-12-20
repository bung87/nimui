## Minimal nimui app: one import, XML in, window out.
##   nim c -r examples/minimal.nim                          (native, SDL3 + Pixie)
##   nim js -d:release -o:minimal.js examples/minimal.nim     (browser, DOM; load hello.js from a page)
import nimui

let app = newAppImpl()
app.options.width = 360
app.options.height = 200
app.options.title = "nimui hello"
app.init(proc() =
  let ui = fromString("""
    <vbox style="padding:16px;spacing:8px;">
      <label text="Hello from nimui" style="font-size:20px;font-bold:true;" />
      <textfield placeholder="type here" width="100%" />
      <button text="Click me" />
    </vbox>""")
  discard screen.instance().addComponent(ui))
app.start()
