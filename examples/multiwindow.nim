## Several OS windows (native, SDL3): each has its own Screen, focus, tooltips and in-app window manager.
##   nim c -r examples/multiwindow.nim
import nimui
import ./../src/nimui/components/label    # (not in the umbrella)

let app = newAppImpl()
app.options.title = "Main window"
app.options.width = 360
app.options.height = 160
var opened = 0

proc openAnother() =
  inc opened
  let n = opened
  discard app.openWindow("Window " & $n, 320, 180, proc(w: NativeWindow) =
    # runs with the new window active: screen.instance() is this window's screen
    let ui = fromString("""<vbox style="padding:12px;spacing:8px;">
      <label id="info" text="" /><textfield placeholder="focus is per window" width="100%" />
      <button id="close" text="Close this window" /></vbox>""")
    discard screen.instance().addComponent(ui)
    findComponent[Label](ui, "info").text = "This is window " & $n
    findComponent[Button](ui, "close").registerEvent(EventClick, proc(e: MouseEvent) = w.close()))

app.init(proc() =
  let ui = fromString("""<vbox style="padding:16px;spacing:8px;">
    <label text="Click to open another window" /><button id="open" text="Open window" /></vbox>""")
  discard screen.instance().addComponent(ui)
  findComponent[Button](ui, "open").registerEvent(EventClick, proc(e: MouseEvent) = openAnother()))
app.start()
