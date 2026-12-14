## Grid container laying out child elements according to a fixed column specification.

import ./box
import ../layouts/vertical_grid_layout
import ../layouts/layout as layoutMod
export box

type
  Grid* = ref object of Box

# --- forward declarations (auto) ---
proc columns*(self: Grid): int
proc `columns=`*(self: Grid, val: int)
proc newGrid*(columns: int = 2): Grid =
  result = Grid()
  let gridLayout = newVerticalGridLayout(columns)
  result.layoutFactory = proc(): Layout = gridLayout
  result.initComponent("Grid", "Box")
  result.addTypeClasses("Grid", "Box")
  Box(result).registerBoxBehaviours()

proc columns*(self: Grid): int =
  if self.layout of VerticalGridLayout:
    VerticalGridLayout(self.layout).columns
  else:
    2

proc `columns=`*(self: Grid, val: int) =
  if self.layout of VerticalGridLayout:
    VerticalGridLayout(self.layout).columns = val
    self.invalidateComponentLayout()


# --- HGrid (improvement over Haxe): grid with a fixed number of ROWS, filled column by column ---
import ../layouts/horizontal_grid_layout

type
  HGrid* = ref object of Box

proc newHGrid*(rows: int = 2): HGrid =
  result = HGrid()
  result.layoutFactory = proc(): Layout = newHorizontalGridLayout(rows)
  result.initComponent("HGrid", "Box")
  result.addTypeClasses("HGrid", "Box")
  Box(result).registerBoxBehaviours()

proc rows*(self: HGrid): int =
  if self.layout of HorizontalGridLayout: HorizontalGridLayout(self.layout).rows else: 2

proc `rows=`*(self: HGrid, val: int) =
  if self.layout of HorizontalGridLayout:
    HorizontalGridLayout(self.layout).rows = val
    self.invalidateComponentLayout()
