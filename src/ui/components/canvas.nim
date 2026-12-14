## Vector and raster surface canvas (port of haxe.ui.components.Canvas):
## command recording via ComponentGraphics + declarative `dataSource` draw commands.

import std/[strutils, math]
import ../core/component
export component
import ../graphics/component_graphics
export component_graphics
import ../data/data_source
import ../behaviours/data_behaviour
import ../behaviours/behaviour
import ../core/component_root
import ../util/variant
import ../util/color

type
  Canvas* = ref object of Component
    graphics*: ComponentGraphics
    cloner*: proc(src: Canvas): Canvas {.closure.}   ## per-class clone factory (Haxe `cloneComponent`); animated canvases register one

  CanvasDataSourceBehaviour* = ref object of DataBehaviour

proc componentGraphics*(self: Canvas): ComponentGraphics {.inline.} = self.graphics

proc fld(item: Variant, name: string, default: float): float =
  ## Haxe: (item.x != null) ? Std.parseFloat(item.x) : default
  if item.hasField(name):
    let v = item.getField(name)
    if v.kind == vkNull: return default
    if v.kind == vkString:
      try: return parseFloat(v.toString())
      except ValueError: return NaN
    return v.toFloat()
  default

proc sfld(item: Variant, name: string): string =
  if item.hasField(name): item.getField(name).toString() else: ""

proc isCmd(id: string, a: string, b: string = ""): bool = id == a or (b.len > 0 and id == b)

method validateData*(self: CanvasDataSourceBehaviour) =
  let v = self.value
  if v.kind != vkDataSource or v.dsVal.isNil: return
  let ds = DataSource[Variant](v.dsVal)
  let canvas = Canvas(self.component)
  let g = canvas.graphics
  for i in 0 ..< ds.size:
    let item = ds.getItem(i)
    let id = item.sfld("id")
    if id == "clear": g.clear()
    elif isCmd(id, "moveTo", "move-to"): g.moveTo(item.fld("x", 0), item.fld("y", 0))
    elif isCmd(id, "lineTo", "line-to"): g.lineTo(item.fld("x", 0), item.fld("y", 0))
    elif isCmd(id, "curveTo", "curve-to"):
      g.curveTo(item.fld("controlX", 0), item.fld("controlY", 0), item.fld("anchorX", 0), item.fld("anchorY", 0))
    elif isCmd(id, "cubicCurveTo", "cubic-curve-to"):
      g.cubicCurveTo(item.fld("controlX", 0), item.fld("controlY", 0), item.fld("controlX2", 0),
                     item.fld("controlY2", 0), item.fld("anchorX", 0), item.fld("anchorY", 0))
    elif isCmd(id, "strokeStyle", "stroke-style"):
      g.strokeStyle(fromString(item.sfld("color")), item.fld("thickness", 1), item.fld("alpha", 1))
    elif isCmd(id, "fillStyle", "fill-style"):
      g.fillStyle(fromString(item.sfld("color")), item.fld("alpha", 1))
    elif id == "rectangle":
      g.rectangle(item.fld("x", 0), item.fld("y", 0), item.fld("width", canvas.width()), item.fld("height", canvas.height()))
    elif id == "image":
      g.image(toVariant(item.sfld("resource")), item.fld("x", 0), item.fld("y", 0), item.fld("width", 0), item.fld("height", 0))
    elif id == "circle": g.circle(item.fld("x", 0), item.fld("y", 0), item.fld("radius", 0))
    elif isCmd(id, "beginPath", "begin-path"): g.beginPath()
    elif isCmd(id, "closePath", "close-path"): g.closePath()
    else: echo "unrecognised draw command: ", id

method validateComponentLayout*(self: Canvas): bool =
  result = procCall self.Component.validateComponentLayout()
  if self.width() <= 0 or self.height() <= 0: return
  self.graphics.resize(self.width(), self.height())

proc initCanvas*(self: Canvas, nodeName: string = "Canvas") =
  ## shared construction, so application components can subclass Canvas (Noise, graphs, ...)
  if nodeName == "Canvas": self.initComponent("Canvas") else: self.initComponent(nodeName, "Canvas")
  self.addTypeClasses("Canvas")
  self.graphics = newComponentGraphics(self)
  self.behaviours.register("dataSource", proc(c: ComponentRoot): Behaviour =
    let b = CanvasDataSourceBehaviour(); b.initBehaviour(c); b)

proc newCanvas*(): Canvas =
  result = Canvas()
  result.initCanvas()

proc cloneCanvas*(src: Canvas): Canvas =
  ## Haxe `canvas.cloneComponent()`: an independent canvas of the same kind and size
  if not src.cloner.isNil: return src.cloner(src)
  result = newCanvas()
  result.width = src.width
  result.height = src.height
  result.graphics.drawCommands = src.graphics.drawCommands
  inc result.graphics.revision
  result.cloner = src.cloner
