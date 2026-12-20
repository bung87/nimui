## Canvas drawing demo for the DOM backend:  tools/js/build.sh tools/js_canvas.nim web
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/components/canvas
import ../src/nimui/util/color except fromString
import ../src/nimui/runtime_component_builder
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/app_impl
import ../src/nimui/backend/image_cache
import ../src/nimui/backend/assets_impl
import ../src/nimui/assets/image_info
import ../src/nimui/toolkit_assets
import ../src/nimui/components/label

let app = newAppImpl()
app.init(proc() =
  let root = fromString("""<vbox padding="12" style="spacing:8px;"><label text="Canvas on the DOM backend"/><label id="encInfo" text="encoding..."/><canvas id="cv" width="240" height="140" style="border:1px solid #999999;"/></vbox>""")
  discard screen.instance().addComponent(root)
  let cv = findComponent[Canvas](root, "cv", recursive = true)
  let g = cv.componentGraphics
  g.strokeStyle(fromComponents(200, 40, 40), 3.0)
  g.moveTo(10, 10); g.lineTo(120, 90)
  g.fillStyle(fromComponents(60, 120, 220), 0.6)
  g.strokeStyle(fromComponents(20, 20, 20), 1.0)
  g.rectangle(130, 15, 90, 50)
  g.circle(60, 90, 25)
  g.strokeStyle(fromComponents(30, 150, 60), 2.0)
  g.moveTo(10, 130); g.curveTo(110, 60, 220, 130)
  g.setPixel(5, 5, fromComponents(0, 0, 0))
  # imageToBytes: re-encode a theme image through the browser and report the PNG signature + size
  let info = getImage("haxeui-core/styles/default/haxeui.png")
  let enc = findComponent[Label](root, "encInfo", recursive = true)
  let assets = newAssetsImpl()
  assets.imageToBytes("png", info, proc(bytes: string) =
    enc.text = "png bytes: " & $bytes.len & " sig: " & (if bytes.len >= 4: $int(bytes[0]) & "," & $int(bytes[1]) & "," & $int(bytes[2]) & "," & $int(bytes[3]) else: "none")))
app.start()
