## Intermediate vector command recording buffer for component display lists.

import ../core/component_base
import ../graphics/draw_command
import ../util/color
import ../util/variant

type
  ComponentGraphicsBase* = ref object of RootObj
    component*: Component
    drawCommands*: seq[DrawCommand]
    revision*: int              ## bumped by every mutation: renderers repaint a canvas only when this (or its size) changed

when defined(js):
  proc pushCmd(g: ComponentGraphicsBase, c: DrawCommand) {.importjs: "#.drawCommands.push(#)".}
    ## fresh command -> list without the deep copy `add` makes on the JS target
else:
  template pushCmd(g: ComponentGraphicsBase, c: DrawCommand) = g.drawCommands.add(c)

proc initComponentGraphicsBase*(self: ComponentGraphicsBase, component: Component) =
  self.component = component
  self.drawCommands = @[]

proc clear*(self: ComponentGraphicsBase) =
  inc self.revision
  self.drawCommands.setLen(0)
  pushCmd(self, drawClear())

proc setPixel*(self: ComponentGraphicsBase, x, y: float, color: Color) =
  inc self.revision
  pushCmd(self, drawSetPixel(x, y, color))

proc moveTo*(self: ComponentGraphicsBase, x, y: float) =
  inc self.revision
  pushCmd(self, drawMoveTo(x, y))

proc lineTo*(self: ComponentGraphicsBase, x, y: float) =
  inc self.revision
  pushCmd(self, drawLineTo(x, y))

proc strokeStyle*(self: ComponentGraphicsBase, color: Color, thickness: float = 1.0, alpha: float = 1.0) =
  inc self.revision
  pushCmd(self, drawStrokeStyle(color, thickness, alpha))

proc circle*(self: ComponentGraphicsBase, x, y, radius: float) =
  inc self.revision
  pushCmd(self, drawCircle(x, y, radius))

proc fillStyle*(self: ComponentGraphicsBase, color: Color, alpha: float = 1.0) =
  inc self.revision
  pushCmd(self, drawFillStyle(color, alpha))

proc curveTo*(self: ComponentGraphicsBase, controlX, controlY, anchorX, anchorY: float) =
  inc self.revision
  pushCmd(self, DrawCommand(
    kind: cmdCurveTo,
    controlX: controlX, controlY: controlY,
    anchorX: anchorX, anchorY: anchorY
  ))

proc cubicCurveTo*(self: ComponentGraphicsBase, controlX1, controlY1, controlX2, controlY2, anchorX, anchorY: float) =
  inc self.revision
  pushCmd(self, DrawCommand(
    kind: cmdCubicCurveTo,
    controlX1: controlX1, controlY1: controlY1,
    controlX2: controlX2, controlY2: controlY2,
    cubicAnchorX: anchorX, cubicAnchorY: anchorY
  ))

proc rectangle*(self: ComponentGraphicsBase, x, y, width, height: float) =
  inc self.revision
  pushCmd(self, drawRectangle(x, y, width, height))

proc image*(self: ComponentGraphicsBase, resource: Variant, x, y, width, height: float) =
  inc self.revision
  pushCmd(self, drawImage(resource, x, y, width, height))

proc beginPath*(self: ComponentGraphicsBase) =
  inc self.revision
  pushCmd(self, drawBeginPath())

proc closePath*(self: ComponentGraphicsBase) =
  inc self.revision
  pushCmd(self, drawClosePath())

method resize*(self: ComponentGraphicsBase, width, height: float) {.base.} =
  discard

method setProperty*(self: ComponentGraphicsBase, name: string, value: string) {.base.} =
  discard
