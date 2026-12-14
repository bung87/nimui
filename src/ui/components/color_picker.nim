## HSV/RGB colour picker (port of haxe.ui.components.ColorPicker + HSVColorPickerImpl).
## The tree is the same XML Haxe declares with @:xml; interactions/graphs follow the Haxe logic.
## (Deviation: the text inputs do not carry allowFocus="false" so they can actually be typed into.)

import std/[options, strutils, math, parseutils]
import ../core/component
export component
import ../core/screen
import ../core/xml_hook
import ../containers/box
import ../containers/stack
import ../containers/grid
import ../components/canvas
import ../graphics/component_graphics
import ../components/slider
import ../components/textfield_proxy
import ../util/color
import ../util/color_util
import ../util/variant
import ../events/ui_event
import ../events/mouse_event

const ColorPickerXml = """
<box width="100%" height="100%">
    <vbox width="100%" height="100%">
        <absolute id="saturationValueContainer" style="clip:true;padding-right: 3px;padding-bottom:3px;" width="100%" height="100%">
            <canvas id="saturationValueGraph" width="100%" height="100%" left="2" top="2" style="pointer-events:true" />
            <box id="saturationValueIndicator" style="pointer-events:none" includeInLayout="false" />
        </absolute>
        <absolute id="hueContainer" width="100%" style="clip:true;">
            <canvas id="hueGraph" width="100%" height="20" left="2" top="2" style="pointer-events:true" />
            <box id="hueIndicator" width="8" height="18" includeInLayout="false" top="3" left="10" />
        </absolute>
        <hbox styleName="controls-preview-container" width="100%">
            <hbox styleName="controls-container" width="100%">
                <image id="prevControls" verticalAlign="center" style="pointer-events:true" />
                <stack id="controlsStack" width="100%" selectedIndex="0">
                    <grid id="hsvControls" columns="4" width="100%" style="spacing:0px">
                        <label text="{{hue}}" styleName="text-tiny" />
                        <slider id="sliderHue" max="360" allowFocus="false" styleName="simple-slider" step="1" />
                        <spacer width="5" />
                        <textfield id="inputHue" restrictChars="0-9" styleName="text-tiny" />
                        <label text="{{saturation}}" styleName="text-tiny" />
                        <slider id="sliderSaturation" allowFocus="false" styleName="simple-slider" />
                        <spacer width="5" />
                        <textfield id="inputSaturation" restrictChars="0-9" styleName="text-tiny" />
                        <label text="{{brightness}}" styleName="text-tiny" />
                        <slider id="sliderValue" allowFocus="false" styleName="simple-slider" />
                        <spacer width="5" />
                        <textfield id="inputValue" restrictChars="0-9" styleName="text-tiny" />
                    </grid>
                    <grid id="rgbControls" columns="4" width="100%" style="spacing:0">
                        <label text="{{red}}" styleName="text-tiny" />
                        <slider id="sliderRed" max="255" allowFocus="false" styleName="simple-slider" />
                        <spacer width="5" />
                        <textfield id="inputRed" restrictChars="0-9" styleName="text-tiny" />
                        <label text="{{green}}" styleName="text-tiny" />
                        <slider id="sliderGreen" max="255" allowFocus="false" styleName="simple-slider" />
                        <spacer width="5" />
                        <textfield id="inputGreen" restrictChars="0-9" styleName="text-tiny" />
                        <label text="{{blue}}" styleName="text-tiny" />
                        <slider id="sliderBlue" max="255" allowFocus="false" styleName="simple-slider" />
                        <spacer width="5" />
                        <textfield id="inputBlue" restrictChars="0-9" styleName="text-tiny" />
                    </grid>
                </stack>
                <image id="nextControls" verticalAlign="center" style="pointer-events:true" />
            </hbox>
            <vbox height="100%" style="spacing: 2px">
                <box id="colorPreviewContainer" width="64" height="100%">
                    <box id="colorPreview" width="100%" height="100%" style="background-color: #ff0000">
                    </box>
                </box>
                <textfield horizontalAlign="center" id="inputHex" styleName="text-tiny" />
            </vbox>
        </hbox>
    </vbox>
</box>
"""

type
  ColorPicker* = ref object of Box
    tree*: Component
    currentColorVal: Color
    hasColor: bool
    hsv: HSV
    rgbf: RGBF
    lastColor: Option[Color]
    svBytes, hueBytes: PixelBuffer
    svLastHue: Option[float]
    suppressChange: bool
    trackingSV, trackingHue: bool
    moveCb, upCb: proc(e: MouseEvent) {.closure.}

proc newColorPicker*(initialColor: Color = Color(0x000000)): ColorPicker

proc `by`(self: ColorPicker, id: string): Component = findComponent[Component](self.tree, id)

proc sv(self: ColorPicker): Canvas = Canvas(self.by("saturationValueGraph"))
proc hueG(self: ColorPicker): Canvas = Canvas(self.by("hueGraph"))
proc sliderOf(self: ColorPicker, id: string): Slider = Slider(self.by(id))
proc inputOf(self: ColorPicker, id: string): TextFieldProxy = asTextField(self.by(id))
proc isHSV(self: ColorPicker): bool = Stack(self.by("controlsStack")).selectedIndex == 0
proc isRGB(self: ColorPicker): bool = Stack(self.by("controlsStack")).selectedIndex == 1

proc onCurrentColorChanged(self: ColorPicker)

proc setRGBF(self: ColorPicker, c: RGBF) =
  self.rgbf = c
  self.hsv = color_util.rgbfToHSV(c.r, c.g, c.b)

proc applyHSV(self: ColorPicker, newHSV: HSV) =
  self.hsv = newHSV
  self.rgbf = color_util.hsvToRGBF(newHSV.h, newHSV.s, newHSV.v)
  self.onCurrentColorChanged()

proc applyRGB(self: ColorPicker, newRGBF: RGBF) =
  self.setRGBF(newRGBF)
  self.onCurrentColorChanged()

proc isDisabled(self: ColorPicker): bool = self.disabled

proc updateSaturationValueGraph(self: ColorPicker) =
  let g = self.sv()
  let cx = int(g.width())
  let cy = int(g.height())
  if cx <= 0 or cy <= 0: return
  var requiresRedraw = true
  if self.svLastHue.isSome and self.svLastHue.get() == self.hsv.h and (not self.svBytes.isNil) and self.svBytes.data.len == cx * cy * 4:
    requiresRedraw = false
    g.graphics.setPixels(self.svBytes.data, cx, cy)
  if self.rgbf.r == 255 and self.rgbf.g == 255 and self.rgbf.b == 255: return
  if requiresRedraw:
    self.svLastHue = some(self.hsv.h)
    self.svBytes = newPixelBuffer(cx * cy * 4)
    let disabled = self.isDisabled()
    let stepX = 100.0 / float(cx)
    let stepY = 100.0 / float(cy)
    for y in 0 ..< cy:
      for x in 0 ..< cx:
        let i = (y * cx + x) * 4
        let p = color_util.hsvToRGBF(self.hsv.h - 1, float(x + 1) * stepX, 100.0 - float(y) * stepY)
        if disabled:
          let gr = byte(color_util.rgbToGray(round(p.r), round(p.g), round(p.b)))
          self.svBytes.data[i] = gr; self.svBytes.data[i + 1] = gr; self.svBytes.data[i + 2] = gr
        else:
          self.svBytes.data[i] = byte(int(p.r)); self.svBytes.data[i + 1] = byte(int(p.g)); self.svBytes.data[i + 2] = byte(int(p.b))
        self.svBytes.data[i + 3] = 0xFF
    g.graphics.setPixels(self.svBytes.data, cx, cy)

proc updateHueGraph(self: ColorPicker) =
  let g = self.hueG()
  let cx = int(g.width())
  let cy = int(g.height())
  if cx <= 0 or cy <= 0: return
  if self.rgbf.r == 255 and self.rgbf.g == 255 and self.rgbf.b == 255: return
  self.hueBytes = newPixelBuffer(cx * cy * 4)
  let disabled = self.isDisabled()
  let step = 360.0 / float(cx)
  for y in 0 ..< cy:
    for x in 0 ..< cx:
      let i = (y * cx + x) * 4
      let c = color_util.hsvToRGBF(float(x) * step, 100, 100)
      if disabled:
        let gr = byte(color_util.rgbToGray(round(c.r), round(c.g), round(c.b)))
        self.hueBytes.data[i] = gr; self.hueBytes.data[i + 1] = gr; self.hueBytes.data[i + 2] = gr
      else:
        self.hueBytes.data[i] = byte(int(c.r)); self.hueBytes.data[i + 1] = byte(int(c.g)); self.hueBytes.data[i + 2] = byte(int(c.b))
      self.hueBytes.data[i + 3] = 0xFF
  g.graphics.setPixels(self.hueBytes.data, cx, cy)

proc svCoordFromHSV(self: ColorPicker, s, v: float): (float, float) =
  let g = self.sv()
  let stepX = 100.0 / max(1.0, g.width())
  let stepY = 100.0 / max(1.0, g.height())
  ((s - 1) / stepX, (100.0 - v) / stepY)

proc hueCoordFromHSV(self: ColorPicker, h: float): (float, float) =
  let step = 360.0 / max(1.0, self.hueG().width() - 10)
  (h / step + 3, 3.0)

proc refresh(self: ColorPicker) =
  ## Haxe validateComponentData
  self.rgbf.r = round(self.rgbf.r)
  self.rgbf.g = round(self.rgbf.g)
  self.rgbf.b = round(self.rgbf.b)
  self.updateSaturationValueGraph()
  self.updateHueGraph()
  let wasSuppressed = self.suppressChange
  self.suppressChange = true            # setting slider/text values must not feed back into applyHSV
  if self.isHSV():
    self.sliderOf("sliderHue").pos = self.hsv.h
    self.sliderOf("sliderSaturation").pos = self.hsv.s
    self.sliderOf("sliderValue").pos = self.hsv.v
    self.inputOf("inputHue").text = $int(round(self.hsv.h))
    self.inputOf("inputSaturation").text = $int(round(self.hsv.s))
    self.inputOf("inputValue").text = $int(round(self.hsv.v))
  elif self.isRGB():
    self.sliderOf("sliderRed").pos = self.rgbf.r
    self.sliderOf("sliderGreen").pos = self.rgbf.g
    self.sliderOf("sliderBlue").pos = self.rgbf.b
    self.inputOf("inputRed").text = $int(round(self.rgbf.r))
    self.inputOf("inputGreen").text = $int(round(self.rgbf.g))
    self.inputOf("inputBlue").text = $int(round(self.rgbf.b))
  let hex = toHex(int(self.rgbf.r), 2) & toHex(int(self.rgbf.g), 2) & toHex(int(self.rgbf.b), 2)
  self.inputOf("inputHex").text = hex
  let (sx, sy) = self.svCoordFromHSV(self.hsv.s, self.hsv.v)
  self.by("saturationValueIndicator").left = float(int(sx))
  self.by("saturationValueIndicator").top = float(int(sy)) - 1
  let (hx, hy) = self.hueCoordFromHSV(self.hsv.h)
  self.by("hueIndicator").left = float(int(hx))
  self.by("hueIndicator").top = float(int(hy))
  self.currentColorVal = fromComponents(int(round(self.rgbf.r)), int(round(self.rgbf.g)), int(round(self.rgbf.b)))
  self.by("colorPreview").customStyle.backgroundColor = some(self.currentColorVal.toInt())
  self.by("colorPreview").invalidateComponentStyle()
  self.suppressChange = wasSuppressed
  if self.lastColor.isNone or self.lastColor.get() != self.currentColorVal:
    self.lastColor = some(self.currentColorVal)
    if not self.suppressChange: self.dispatch(newUIEvent(EventChange))

proc onCurrentColorChanged(self: ColorPicker) =
  if self.tree.isNil: return
  self.refresh()

proc currentColor*(self: ColorPicker): Color = self.currentColorVal
proc `currentColor=`*(self: ColorPicker, value: Color) =
  self.hsv = color_util.toHSV(value)
  self.rgbf = RGBF(r: float(value.r), g: float(value.g), b: float(value.b))
  self.currentColorVal = value
  self.hasColor = true
  self.onCurrentColorChanged()

proc parseNum(s: string, maxV: float): Option[float] =
  if s.len == 0: return none(float)
  var v = 0.0
  try: v = parseFloat(s)
  except ValueError: v = 0
  some(min(v, maxV))

proc bindEvents(self: ColorPicker) =
  let p = self
  # sliders -> colour
  p.sliderOf("sliderHue").registerEvent(EventChange, proc(e: UIEvent) =
    if not p.suppressChange: p.applyHSV(HSV(h: p.sliderOf("sliderHue").pos, s: p.hsv.s, v: p.hsv.v)))
  p.sliderOf("sliderSaturation").registerEvent(EventChange, proc(e: UIEvent) =
    if not p.suppressChange: p.applyHSV(HSV(h: p.hsv.h, s: p.sliderOf("sliderSaturation").pos, v: p.hsv.v)))
  p.sliderOf("sliderValue").registerEvent(EventChange, proc(e: UIEvent) =
    if not p.suppressChange: p.applyHSV(HSV(h: p.hsv.h, s: p.hsv.s, v: p.sliderOf("sliderValue").pos)))
  p.sliderOf("sliderRed").registerEvent(EventChange, proc(e: UIEvent) =
    if not p.suppressChange: p.applyHSV(color_util.rgbfToHSV(p.sliderOf("sliderRed").pos, p.rgbf.g, p.rgbf.b)))
  p.sliderOf("sliderGreen").registerEvent(EventChange, proc(e: UIEvent) =
    if not p.suppressChange: p.applyHSV(color_util.rgbfToHSV(p.rgbf.r, p.sliderOf("sliderGreen").pos, p.rgbf.b)))
  p.sliderOf("sliderBlue").registerEvent(EventChange, proc(e: UIEvent) =
    if not p.suppressChange: p.applyHSV(color_util.rgbfToHSV(p.rgbf.r, p.rgbf.g, p.sliderOf("sliderBlue").pos)))
  # numeric inputs -> sliders (Haxe clamps and lets the slider change event apply it)
  proc bindInput(inputId, sliderId: string, maxV: float) =
    p.inputOf(inputId).onChange(proc() =
      if p.suppressChange: return
      let v = parseNum(p.inputOf(inputId).text, maxV)
      if v.isSome: p.sliderOf(sliderId).pos = v.get())
  bindInput("inputHue", "sliderHue", 360)
  bindInput("inputSaturation", "sliderSaturation", 100)
  bindInput("inputValue", "sliderValue", 100)
  bindInput("inputRed", "sliderRed", 255)
  bindInput("inputGreen", "sliderGreen", 255)
  bindInput("inputBlue", "sliderBlue", 255)
  p.inputOf("inputHex").onChange(proc() =
    if p.suppressChange or p.trackingSV or p.trackingHue: return
    let t = p.inputOf("inputHex").text
    if t.len != 6: return
    var r, g, b: int
    try:
      r = parseHexInt(t[0 ..< 2]); g = parseHexInt(t[2 ..< 4]); b = parseHexInt(t[4 ..< 6])
    except ValueError: return
    p.applyRGB(RGBF(r: float(r), g: float(g), b: float(b))))
  # control pages
  Stack(p.by("controlsStack")).registerEvent(EventChange, proc(e: UIEvent) = p.onCurrentColorChanged())
  p.by("prevControls").registerEvent(EventClick, proc(e: MouseEvent) = Stack(p.by("controlsStack")).prevPage())
  p.by("nextControls").registerEvent(EventClick, proc(e: MouseEvent) = Stack(p.by("controlsStack")).nextPage())
  # graphs repaint when their size becomes known / changes
  p.sv().registerEvent(EventResize, proc(e: UIEvent) =
    p.svLastHue = none(float)
    p.updateSaturationValueGraph())
  p.hueG().registerEvent(EventResize, proc(e: UIEvent) = p.updateHueGraph())
  # graphs
  proc applyHSVFromCoord(x, y: float) =
    let g = p.sv()
    let cx = g.width(); let cy = g.height()
    let xx = clamp(x, 0.0, cx); let yy = clamp(y, 0.0, cy)
    p.hsv = HSV(h: p.hsv.h, s: xx * (100.0 / cx), v: 100.0 - yy * (100.0 / cy))
    p.rgbf = color_util.hsvToRGBF(p.hsv.h, p.hsv.s, p.hsv.v)
    p.onCurrentColorChanged()
  proc applyHueFromCoord(x: float) =
    let step = 360.0 / (p.hueG().width() - 10)
    p.applyHSV(HSV(h: (x - 3) * step, s: p.hsv.s, v: p.hsv.v))
  p.moveCb = proc(e: MouseEvent) =
    if p.trackingSV:
      let sx = p.sv().screenLeft(); let sy = p.sv().screenTop()
      applyHSVFromCoord(e.screenX - sx, e.screenY - sy)
    elif p.trackingHue:
      let hx = p.hueG().screenLeft()
      applyHueFromCoord(e.screenX - hx)
  p.upCb = proc(e: MouseEvent) =
    p.trackingSV = false
    p.trackingHue = false
    screen.instance().unregisterEvent(EventMouseMove, p.moveCb)
    screen.instance().unregisterEvent(EventMouseUp, p.upCb)
  p.sv().registerEvent(EventMouseDown, proc(e: MouseEvent) =
    e.canceled = true
    p.trackingSV = true
    screen.instance().registerEvent(EventMouseMove, p.moveCb)
    screen.instance().registerEvent(EventMouseUp, p.upCb)
    let sx = p.sv().screenLeft(); let sy = p.sv().screenTop()
    applyHSVFromCoord(e.screenX - sx, e.screenY - sy))
  p.hueG().registerEvent(EventMouseDown, proc(e: MouseEvent) =
    e.canceled = true
    p.trackingHue = true
    screen.instance().registerEvent(EventMouseMove, p.moveCb)
    screen.instance().registerEvent(EventMouseUp, p.upCb)
    let hx = p.hueG().screenLeft()
    applyHueFromCoord(e.screenX - hx))

method onReady*(self: ColorPicker) =
  procCall self.Box.onReady()
  self.svLastHue = none(float)
  self.sv().syncComponentValidation()
  self.refresh()

proc newColorPicker*(initialColor: Color = Color(0x000000)): ColorPicker =
  result = ColorPicker(suppressChange: true)
  result.initComponent("ColorPicker", "Box")
  result.addTypeClasses("ColorPicker", "Box")
  Box(result).registerBoxBehaviours()
  result.tree = buildXml(ColorPickerXml)
  discard result.addComponent(result.tree)
  result.bindEvents()
  result.currentColor = initialColor
  result.suppressChange = false
