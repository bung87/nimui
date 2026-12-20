## Central factory registry instantiating layout strategies by string name.

import std/[strutils, tables]
import ./layout as layoutMod
export layoutMod
import ./default_layout
export default_layout
import ./absolute_layout
import ./horizontal_layout
export horizontal_layout
import ./vertical_layout
import ./horizontal_continuous_layout
import ./horizontal_grid_layout
import ./vertical_grid_layout

type
  LayoutCreator* = proc(): Layout {.closure.}

var gLayoutRegistry = initTable[string, LayoutCreator]()

proc register*(name: string, creator: LayoutCreator) =
  gLayoutRegistry[name.toLowerAscii()] = creator

proc createFromName*(name: string): Layout =
  let clean = name.toLowerAscii().strip()
  if gLayoutRegistry.hasKey(clean):
    return gLayoutRegistry[clean]()
  newDefaultLayout()

# Register core layout strategies
register("default", proc(): Layout = newDefaultLayout())
register("absolute", proc(): Layout = newAbsoluteLayout())
register("horizontal", proc(): Layout = newHorizontalLayout())
register("vertical", proc(): Layout = newVerticalLayout())
register("continuous", proc(): Layout = newHorizontalContinuousLayout())
register("horizontal-grid", proc(): Layout = newHorizontalGridLayout())
register("vertical-grid", proc(): Layout = newVerticalGridLayout())
