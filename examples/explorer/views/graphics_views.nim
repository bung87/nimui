## Ports of SimplePaintView, FiltersView and AppIconView (title only).
import std/[strutils, options]
import ../../../src/nimui/containers/dialogs/dialog
import ../../../src/nimui/containers/dialogs/dialog_button
import ../../../src/nimui/containers/box
import ../../../src/nimui/components/canvas
import ../../../src/nimui/components/slider
import ../../../src/nimui/components/check_box
import ../../../src/nimui/components/button
import ../../../src/nimui/components/drop_down
import ../../../src/nimui/util/timer
from ../../../src/nimui/util/color as ucolor import nil
import ../../../src/nimui/runtime_component_builder
import ../../../src/nimui/core/screen
import ../view_registry
import ./util

# ------------------------------------------------------------------------------------------ SimplePaint
const toolboxXml = """<dialog title="Colors" closable="false" modal="false">
    <style>
        .color-button { width: 32px; height: 32px; padding: 4px; border: none; background-color: none; }
        .color-button:down { background-color: $accent-color; }
        .color-button .box { width: 24px; height: 24px; border: 1px solid black; }
    </style>
    <grid id="colorGrid" style="spacing:0px;" columns="2"></grid>
    <dropdown id="thicknessSelector" width="100%" dropdownSize="-1" selectedIndex="2">
        <data><item text="1" /><item text="2" /><item text="3" /><item text="4" /><item text="5" /></data>
    </dropdown>
    <color-picker-popup id="colorPicker" width="100%" selectedItem="black" />
</dialog>"""
const paintColors = ["#000000", "#ffffff", "#7f7f7f", "#c3c3c3", "#880015", "#b97a57", "#ed1c24", "#ffaec9", "#ff7f27", "#ffc90e",
                     "#fff200", "#efe4b0", "#22b14c", "#b5e61d", "#00a2e8", "#99d9ea", "#3f48cc", "#7092be", "#a349a4", "#c8bfe7"]

type ToolBox = ref object
  dlg: Dialog
  color: string
  thickness: float
  onChanged: proc() {.closure.}

proc selectColor(tb: ToolBox, grid: Component, chosen: Component) =
  for b in grid.childComponents:
    if b of Button: Button(b).selected = (b == chosen)
  let box = find(chosen, "colorSwatch")
  tb.color = paintColors[0]
  for i, b in grid.childComponents:
    if b == chosen: tb.color = paintColors[i]
  if not tb.onChanged.isNil: tb.onChanged()

proc addColorButton(tb: ToolBox, grid: Component, color: string, selected: bool) =
  let b = newButton()
  b.addClass("color-button")
  b.toggle = true
  b.selected = selected
  let box = newBox()
  box.id = "colorSwatch"
  box.setStyleString("background-color: " & color)
  discard b.addComponent(box)
  let bb = b
  b.registerEvent(EventClick, proc(e: MouseEvent) = tb.selectColor(grid, bb))
  discard grid.addComponent(b)

proc newToolBox(): ToolBox =
  result = ToolBox(color: "#000000", thickness: 2.0)
  result.dlg = Dialog(fromString(toolboxXml))
  let grid = find(result.dlg, "colorGrid")
  for i, c in paintColors: result.addColorButton(grid, c, i == 0)
  let tb = result
  find(result.dlg, "thicknessSelector").registerEvent(EventChange, proc(e: UIEvent) =
    tb.thickness = try: parseFloat(DropDown(find(tb.dlg, "thicknessSelector")).selectedItem.getField("text").toString()) except ValueError: 2.0
    if not tb.onChanged.isNil: tb.onChanged())

var gToolbox: ToolBox = nil

proc simplePaint(root: Component) =
  let tb = newToolBox()
  gToolbox = tb
  let canvas = Canvas(find(root, "canvas"))
  let container = find(root, "canvasContainer")
  tb.dlg.left = container.screenLeft + container.width() - 150
  tb.dlg.top = container.screenTop + 20
  tb.onChanged = proc() = canvas.graphics.strokeStyle(ucolor.fromString(tb.color), tb.thickness)
  tb.onChanged()
  tb.dlg.showDialog(false)
  var down = false
  canvas.registerEvent(EventMouseDown, proc(e: MouseEvent) =
    down = true
    canvas.graphics.moveTo(e.localX, e.localY))
  canvas.registerEvent(EventMouseMove, proc(e: MouseEvent) =
    if down: canvas.graphics.lineTo(e.localX, e.localY))
  canvas.registerEvent(EventMouseUp, proc(e: MouseEvent) = down = false)

proc simplePaintHidden(root: Component) =
  if not gToolbox.isNil:
    gToolbox.dlg.hideDialog(DialogButtonCancel)
    gToolbox = nil

# -------------------------------------------------------------------------------------------- Filters
proc filtersView(root: Component) =
  proc text(id: string): string = find(root, id).text
  proc apply(targetBase: string, textId: string, css: string) =
    find(root, targetBase & "Target1").setStyleString(css)
    find(root, targetBase & "Target2").setStyleString(css)
    find(root, textId).behaviours.set("text", v(css))
  proc num(id: string): string =
    let x = Slider(find(root, id)).pos
    if x == float(int(x)): $int(x) else: $x
  proc selectedColor(id: string): string =
    let it = DropDown(find(root, id)).selectedItem
    (if it.kind == vkInt: "#" & toHex(it.intVal and 0xFFFFFF, 6) else: it.toString())
  proc updateCompound() =
    var parts: seq[string]
    for (cb, tid) in [("compoundApplyBlurCheckbox", "blurText"), ("compoundApplyBoxShadowCheckbox", "boxShadowText"),
                      ("compoundApplyGrayscaleCheckbox", "grayscaleText"), ("compoundApplyTintCheckbox", "tintText")]:
      if CheckBox(find(root, cb)).selected: parts.add text(tid).replace("filter: ", "")
    if parts.len == 0:
      find(root, "compoundTarget1").setStyleString("filter: none")
      find(root, "compoundTarget2").setStyleString("filter: none")
    else: apply("compound", "compoundText", "filter: " & parts.join(" "))
  root.onChange("blurAmountSlider", proc(e: UIEvent) =
    apply("blur", "blurText", "filter: blur(" & num("blurAmountSlider") & "px)"); updateCompound())
  for id in ["boxShadowOffsetX", "boxShadowOffsetY", "boxShadowColor", "boxShadowAlpha", "boxShadowBlurRadius", "boxShadowSpreadRadius", "boxShadowInset"]:
    root.onChange(id, proc(e: UIEvent) =
      apply("boxShadow", "boxShadowText", "filter: box-shadow(" & num("boxShadowOffsetX") & "px, " & num("boxShadowOffsetY") & "px, " &
            selectedColor("boxShadowColor") & ", " & num("boxShadowAlpha") & ", " & num("boxShadowBlurRadius") & "px, " &
            num("boxShadowSpreadRadius") & "px, " & $CheckBox(find(root, "boxShadowInset")).selected & ")"); updateCompound())
  root.onChange("grayscaleAmountSlider", proc(e: UIEvent) =
    apply("grayscale", "grayscaleText", "filter: grayscale(" & num("grayscaleAmountSlider") & ")"); updateCompound())
  for id in ["tintColor", "tintAmountSlider"]:
    root.onChange(id, proc(e: UIEvent) =
      apply("tint", "tintText", "filter: tint(" & selectedColor("tintColor") & ", " & num("tintAmountSlider") & ")"); updateCompound())
  for id in ["compoundApplyBlurCheckbox", "compoundApplyBoxShadowCheckbox", "compoundApplyGrayscaleCheckbox", "compoundApplyTintCheckbox"]:
    root.onChange(id, proc(e: UIEvent) = updateCompound())

# --------------------------------------------------------------------------------------------- AppIcon
var gIconTimer: Timer = nil
var gAppTitle*: proc(s: string) {.closure.} = nil     # set by the app (window title); icons are not supported by the native backend

proc appIcon(root: Component) =
  proc reset() =
    if not gIconTimer.isNil: gIconTimer.stop(); gIconTimer = nil
    if not gAppTitle.isNil: gAppTitle("Component Explorer - HaxeUI")
  let startStop = find(root, "startStopButton")
  root.onClick("startStopButton", proc(e: MouseEvent) =
    if startStop.text == "Start":
      startStop.behaviours.set("text", v("Stop"))
      reset()
      if not gAppTitle.isNil: gAppTitle("Loading")
      gIconTimer = newTimer(60, proc() = discard)
    else:
      startStop.behaviours.set("text", v("Start"))
      reset())
  root.onClick("setIconButton", proc(e: MouseEvent) = startStop.behaviours.set("text", v("Start")); reset())
  root.onClick("resetIconButton", proc(e: MouseEvent) = startStop.behaviours.set("text", v("Start")); reset())

proc appIconHidden(root: Component) =
  if not gIconTimer.isNil: gIconTimer.stop(); gIconTimer = nil

proc registerGraphicsViews*() =
  registerView("SimplePaintView", simplePaint, hidden = simplePaintHidden)
  registerView("FiltersView", filtersView)
  registerView("AppIconView", appIcon, hidden = appIconHidden)
