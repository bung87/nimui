## Ports of the explorer's custom components (src/custom/*.hx): Noise, MiniGraph, ColorTable, DemoGraph,
## MyListViewItemRenderer, PropertyGroupVector / PropertyGroupArray, IFrame. Registered as XML tags.
import std/[options, math, random, strutils]
import ../../src/nimui/core/component
import ../../src/nimui/core/item_renderer
import ../../src/nimui/call_later
import ../../src/nimui/runtime_component_builder
import ../../src/nimui/util/variant
from ../../src/nimui/util/color as ucolor import nil
import ../../src/nimui/containers/box
import ../../src/nimui/components/canvas
import ../../src/nimui/graphics/component_graphics
import ../../src/nimui/components/label
import ../../src/nimui/components/image
import ../../src/nimui/components/button
import ../../src/nimui/events/ui_event
import ../../src/nimui/events/mouse_event
import ../../src/nimui/events/item_renderer_event

# ----------------------------------------------------------------------------------------------- Noise
type Noise* = ref object of Canvas
  onlyReds*, onlyGreens*, onlyBlues*: bool
  skipFrame: bool
  pixels: PixelBuffer

var noiseSeed: uint32 = 2463534242'u32
proc noiseRand(): uint32 {.inline.} =
  ## xorshift32 (cheap on every target; std/random's xoshiro is very slow on the JS backend)
  noiseSeed = noiseSeed xor (noiseSeed shl 13)
  noiseSeed = noiseSeed xor (noiseSeed shr 17)
  noiseSeed = noiseSeed xor (noiseSeed shl 5)
  noiseSeed

{.push overflowChecks: off, rangeChecks: off, boundChecks: off.}   # pixel loops: plain int maths, no int64 (see addendum 49)
proc noiseFrame(self: Noise) =
  if self.isDisposed: return
  if self.skipFrame:                       # slow down by skipping every other frame (as the original does)
    self.skipFrame = false
    callLater(proc() = noiseFrame(self))
    return
  self.skipFrame = true
  let w = int(self.width())
  let h = int(self.height())
  if w <= 0 or h <= 0:
    callLater(proc() = noiseFrame(self))
    return
  if self.pixels.isNil or self.pixels.data.len != w * h * 4: self.pixels = newPixelBuffer(w * h * 4)
  template px: untyped = self.pixels.data
  var n = 0
  for _ in 0 ..< w * h:
    let rnd = noiseRand()
    var r = byte((rnd and 0xFF'u32) mod 255)
    var g = byte(((rnd shr 8) and 0xFF'u32) mod 255)
    var b = byte(((rnd shr 16) and 0xFF'u32) mod 255)
    if self.onlyReds: g = 0; b = 0
    elif self.onlyGreens: r = 0; b = 0
    elif self.onlyBlues: r = 0; g = 0
    px[n] = r; px[n + 1] = g; px[n + 2] = b; px[n + 3] = 255
    n += 4
  self.graphics.clear()
  self.graphics.setPixels(px, w, h)
  callLater(proc() = noiseFrame(self))

method onReady*(self: Noise) =
  procCall self.Canvas.onReady()
  noiseFrame(self)

proc newNoise*(): Noise =
  result = Noise()
  result.initCanvas("Noise")
  result.cloner = proc(src: Canvas): Canvas =    # canvases used as icons are cloned: each clone animates on its own
    let o = Noise(src)
    let n = newNoise()
    n.onlyReds = o.onlyReds; n.onlyGreens = o.onlyGreens; n.onlyBlues = o.onlyBlues
    n.width = o.width; n.height = o.height
    n

# -------------------------------------------------------------------------------------------- MiniGraph
type MiniGraph* = ref object of Canvas
  dataPoints: seq[int]
  skipFrame: bool
  pixels: PixelBuffer

proc generatePoint(self: MiniGraph) =
  let cx = int(self.width())
  let cy = int(self.height())
  var next = rand(max(1, cy))
  if self.dataPoints.len > 0:
    let prev = self.dataPoints[^1]
    next = (if rand(1.0) > 0.5: prev + rand(1) else: prev - rand(1))
  next = clamp(next, 3, max(3, cy - 3))
  self.dataPoints.add next
  if self.dataPoints.len > cx and self.dataPoints.len > 0: self.dataPoints.delete(0)

proc miniFrame(self: MiniGraph) =
  if self.isDisposed: return
  if self.skipFrame:
    self.skipFrame = false
    callLater(proc() = miniFrame(self))
    return
  self.skipFrame = true
  let cx = int(self.width())
  let cy = int(self.height())
  if cx <= 0 or cy <= 0:
    callLater(proc() = miniFrame(self))
    return
  if self.pixels.isNil or self.pixels.data.len != cx * cy * 4:
    self.pixels = newPixelBuffer(cx * cy * 4)
    while self.dataPoints.len < cx: self.generatePoint()
  template px: untyped = self.pixels.data
  self.generatePoint()
  for x in 0 ..< cx:
    let data = (if x < self.dataPoints.len: self.dataPoints[x] else: 0)
    for y in 0 ..< cy:
      let n = (y * cx + x) * 4
      var r, g, b, a = 0
      if data >= cy - y:
        r = 0x9c; g = 0xb4; b = 0xdb; a = 0xa0
        if data == cy - y: r = 0x4e; g = 0x73; b = 0xb5
      px[n] = byte(r); px[n + 1] = byte(g); px[n + 2] = byte(b); px[n + 3] = byte(a)
  self.graphics.clear()
  self.graphics.setPixels(px, cx, cy)
  callLater(proc() = miniFrame(self))

method onReady*(self: MiniGraph) =
  procCall self.Canvas.onReady()
  miniFrame(self)

proc newMiniGraph*(): MiniGraph =
  result = MiniGraph()
  result.initCanvas("MiniGraph")
  result.cloner = proc(src: Canvas): Canvas =
    let g = newMiniGraph()
    g.width = src.width; g.height = src.height
    g

# -------------------------------------------------------------------------------------------- ColorTable
type ColorTable* = ref object of Canvas
  n: int
  dir: int
  pixels: PixelBuffer

proc colorFrame(self: ColorTable) =
  if self.isDisposed: return
  let w = int(self.width())
  let h = int(self.height())
  if w <= 0 or h <= 0:
    callLater(proc() = colorFrame(self))
    return
  if self.pixels.isNil or self.pixels.data.len != w * h * 4: self.pixels = newPixelBuffer(w * h * 4)
  template px: untyped = self.pixels.data
  # same maths as the original per-pixel HSV conversion (saturation 1.0), with everything that only depends on the
  # column (hue sector + fraction) hoisted out of the row loop
  let hf = float(h)
  for i in 0 ..< w:
    let hue = float(i * self.n) / float(w)
    let h6 = hue / 60.0
    let fl = floor(h6)
    let hi = int(fl) mod 6
    let f = h6 - fl
    for j in 0 ..< h:
      let vv = float(h - j) / hf * 255.0
      let v = byte(int(vv))
      let pp = byte(int(vv * (1.0 - 1.0)))
      let q = byte(int(vv * (1.0 - f)))
      let t = byte(int(vv * (1.0 - (1.0 - f))))
      let p = j * (w * 4) + i * 4
      case hi
      of 0: px[p] = v; px[p+1] = t; px[p+2] = pp
      of 1: px[p] = q; px[p+1] = v; px[p+2] = pp
      of 2: px[p] = pp; px[p+1] = v; px[p+2] = t
      of 3: px[p] = pp; px[p+1] = q; px[p+2] = v
      of 4: px[p] = t; px[p+1] = pp; px[p+2] = v
      else: px[p] = v; px[p+1] = pp; px[p+2] = q
      px[p+3] = 255
  self.graphics.clear()
  self.graphics.setPixels(px, w, h)
  if self.dir == 0:
    dec self.n
    if self.n < 0: self.dir = 1; self.n = 0
  else:
    inc self.n
    if self.n > 360: self.dir = 0; self.n = 360
  callLater(proc() = colorFrame(self))

method onReady*(self: ColorTable) =
  procCall self.Canvas.onReady()
  colorFrame(self)

proc newColorTable*(): ColorTable =
  result = ColorTable(n: 360)
  result.initCanvas("ColorTable")

# --------------------------------------------------------------------------------------------- DemoGraph
type DemoGraph* = ref object of Canvas
  offset1: float
  offset1Up: bool
  aOff, bOff, cOff: float
  aUp, bUp, cUp: bool

proc cubic(g: ComponentGraphics, sx, sy, x1, y1, x2, y2, x, y: float) =
  g.fillStyle(ucolor.fromString("#2D70E7"), 0.1)
  g.strokeStyle(ucolor.fromString("#2D70E7"))
  g.moveTo(sx, sy)
  g.cubicCurveTo(x1, y1, x2, y2, x, y)
  g.strokeStyle(ucolor.fromString("#B41C2B"))
  g.moveTo(sx, sy); g.lineTo(x1, y1)
  g.strokeStyle(ucolor.fromString("#B41C2B"))
  g.moveTo(x2, y2); g.lineTo(x, y)

{.pop.}

proc demoFrame(self: DemoGraph) =
  if self.isDisposed: return
  let g = self.graphics
  g.clear()
  # grid
  let size = 0.5
  g.strokeStyle(ucolor.fromString("#d2d2d2"), size)
  for x in 0 .. 52:
    g.moveTo(float(x) * 10 + size, 0); g.lineTo(float(x) * 10 + size, 420)
  for y in 0 .. 42:
    g.moveTo(0, float(y) * 10 + size); g.lineTo(520, float(y) * 10 + size)
  let o = self.offset1
  for row in [10.0, 60.0, 110.0]:
    let k = (row - 10.0) / 50.0
    let c = 10.0 + 10.0 * (if k == 0: 1.0 else: 3.0 * k + 1.0) * 0.0   # control height used by the original: 20 / 80 / 140
    let h = (if row == 10.0: 20.0 elif row == 60.0: 80.0 else: 140.0)
    discard c
    g.cubic(10 - o, row, 20 + o, h, 40 - o, h, 50 + o, row)
    g.cubic(70 - o, row, 70 + o, h, 110 - o, h, 110 + o, row)
    g.cubic(130 - o, row, 120 + o, h, 180 - o, h, 170 + o, row)
  self.offset1 += (if self.offset1Up: 0.1 else: -0.1)
  if self.offset1 > 10: self.offset1Up = false
  elif self.offset1 < 0: self.offset1Up = true
  let ax = 110.0 + self.aOff
  let by = 10.0 + self.bOff
  let cx = 510.0 - self.cOff
  g.strokeStyle(ucolor.fromString("#B41C2B"), 2)
  g.moveTo(ax, 410); g.lineTo(310, by)
  g.moveTo(310, by); g.lineTo(cx, 410)
  g.moveTo(cx, 410); g.lineTo(ax, 410)
  for (px, py) in [(ax, 410.0), (310.0, by), (cx, 410.0)]:
    g.strokeStyle(ucolor.fromString("#B41C2B"), 2)
    g.fillStyle(ucolor.fromString("#B41C2B"))
    g.circle(px, py, 3)
  g.fillStyle(ucolor.fromString("#2D70E7"), 0.1)
  g.strokeStyle(ucolor.fromString("#2D70E7"), 2)
  g.moveTo(ax, 410); g.curveTo(310, by, cx, 410)
  proc bounce(v: var float, up: var bool, limit: float) =
    v += (if up: 1.0 else: -1.0)
    if v > limit: up = false
    elif v < 0: up = true
  bounce(self.aOff, self.aUp, 100)
  bounce(self.bOff, self.bUp, 150)
  bounce(self.cOff, self.cUp, 100)
  callLater(proc() = demoFrame(self))

method onReady*(self: DemoGraph) =
  procCall self.Canvas.onReady()
  demoFrame(self)

proc newDemoGraph*(): DemoGraph =
  result = DemoGraph(offset1Up: true, aUp: true, bUp: true, cUp: true)
  result.initCanvas("DemoGraph")

# ----------------------------------------------------------------------------- MyListViewItemRenderer
const myRendererXml = """<item-renderer width="100%" layout="horizontal">
    <image id="theIcon" verticalAlign="center" />
    <label id="theLabel" width="100%" verticalAlign="center" />
    <button id="theButton" width="90" />
    <button id="theDeleteButton" text="Delete" width="90" />
</item-renderer>"""

proc newMyListViewItemRenderer*(): Component =
  let r = ItemRenderer(fromString(myRendererXml))
  let rr = r
  r.registerEvent(EventRendererDataChanged, proc(e: ItemRendererEvent) =
    let d = rr.data
    if d.isNull or not d.isObject: return
    let theLabel = findComponent[Component](rr, "theLabel", recursive = true)
    let theIcon = findComponent[Component](rr, "theIcon", recursive = true)
    let theButton = findComponent[Component](rr, "theButton", recursive = true)
    let del = findComponent[Component](rr, "theDeleteButton", recursive = true)
    theLabel.behaviours.set("text", toVariant(d.getField("firstName").toString() & " " & d.getField("lastName").toString() &
                                               " (" & d.getField("username").toString() & ")"))
    if d.getField("active").toString() == "true":
      theIcon.behaviours.set("resource", toVariant("haxeui-core/styles/shared/tick-small.png"))
      theButton.behaviours.set("text", toVariant("Deactivate"))
      del.disabled = true
    else:
      theIcon.behaviours.set("resource", toVariant("haxeui-core/styles/shared/error-small.png"))
      theButton.behaviours.set("text", toVariant("Activate"))
      del.disabled = false)
  Component(r)

# ---------------------------------------------------------------------------------------------- IFrame
proc newIFrame*(): Component =
  ## a browser-only element in the original; natively a placeholder is shown
  let b = fromString("""<vbox style="border:1px solid #cccccc;padding:8px;"><label text="(iframe: browser backend only)"/></vbox>""")
  Component(b)

var registerCustomComponentsExtra*: proc() {.closure.} = nil

proc registerCustomComponents*() =
  if not registerCustomComponentsExtra.isNil: registerCustomComponentsExtra()
  registerComponentTag("noise", proc(): Component = Component(newNoise()))
  registerComponentProperty("noise", "onlyReds", proc(c: Component, v: string) = Noise(c).onlyReds = parseBool(v))
  registerComponentProperty("noise", "onlyGreens", proc(c: Component, v: string) = Noise(c).onlyGreens = parseBool(v))
  registerComponentProperty("noise", "onlyBlues", proc(c: Component, v: string) = Noise(c).onlyBlues = parseBool(v))
  registerComponentTag("minigraph", proc(): Component = Component(newMiniGraph()))
  registerComponentTag("colortable", proc(): Component = Component(newColorTable()))
  registerComponentTag("demograph", proc(): Component = Component(newDemoGraph()))
  registerComponentTag("my-list-view-item-renderer", newMyListViewItemRenderer)
  registerComponentTag("iframe", newIFrame)
  registerComponentProperty("iframe", "url", proc(c: Component, v: string) = discard)

# ------------------------------------------------------------------------------- property group widgets
import ../../src/nimui/containers/properties/property
import ../../src/nimui/containers/properties/property_group

proc collectProps(c: Component, acc: var seq[Component]) =
  for ch in c.childComponents:
    if ch of Property: acc.add ch
    collectProps(ch, acc)

proc newPropertyGroupVector*(): Component =
  let g = fromString("""<property-group>
    <header verticalAlign="center" style="spacing: 5px;">
        <label id="labelX" styleName="mini-badge" style="font-size: 10px" />
        <label id="labelY" styleName="mini-badge" style="font-size: 10px" />
        <label id="labelZ" styleName="mini-badge" style="font-size: 10px" />
    </header>
    <property id="propX" label="X" type="number" value="1" />
    <property id="propY" label="Y" type="number" value="2" />
    <property id="propZ" label="Z" type="number" value="3" />
</property-group>""")
  let grp = g
  proc refresh(e: UIEvent) =
    for (lbl, prop, name) in [("labelX", "propX", "X"), ("labelY", "propY", "Y"), ("labelZ", "propZ", "Z")]:
      findComponent[Component](grp, lbl, recursive = true).behaviours.set("text",
        toVariant(name & ": " & findComponent[Component](grp, prop, recursive = true).value.toString()))
  for p in ["propX", "propY", "propZ"]: findComponent[Component](grp, p, recursive = true).registerEvent(EventChange, refresh)
  g

proc newPropertyGroupArray*(): Component =
  let g = fromString("""<property-group>
    <header verticalAlign="center" style="spacing: 5px;">
        <label id="countLabel" styleName="mini-badge" verticalAlign="center" text="0 items" style="font-size: 10px" />
        <button id="addButton" text="+" style="font-size: 10px; padding: 3px 6px;" />
    </header>
</property-group>""")
  let grp = g
  proc updateCount() =
    var props: seq[Component]
    collectProps(grp, props)
    findComponent[Component](grp, "countLabel", recursive = true).behaviours.set("text",
      toVariant($props.len & (if props.len == 1: " item" else: " items")))
    grp.behaviours.set("collapsed", toVariant(props.len == 0))
  proc removeItem(item: Component) =
    discard grp.removeComponent(item)
    updateCount()
    var props: seq[Component]
    collectProps(grp, props)
    for i, p in props: p.behaviours.set("label", toVariant("Color " & $i))
  findComponent[Component](grp, "addButton", recursive = true).registerEvent(EventClick, proc(e: MouseEvent) =
    var props: seq[Component]
    collectProps(grp, props)
    let item = fromString("""<property type="color">
    <hbox verticalAlign="center" width="100%" style="padding-right: 5px">
        <label width="100%" verticalAlign="center" />
        <image id="deleteButton" resource="icons/actions/delete.png" verticalAlign="center" style="pointer-events:all" />
    </hbox>
</property>""")
    item.behaviours.set("value", toVariant(rand(0xffffff)))
    item.behaviours.set("label", toVariant("Color " & $props.len))
    let it = item
    findComponent[Component](item, "deleteButton", recursive = true).registerEvent(EventClick, proc(e: MouseEvent) = removeItem(it))
    discard grp.addComponent(item)
    updateCount())
  g

registerCustomComponentsExtra = proc() =
  registerComponentTag("property-group-vector", newPropertyGroupVector)
  registerComponentTag("property-group-array", newPropertyGroupArray)
