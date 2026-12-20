## Port of CanvasAsIconsView: components (canvases) used as button icons, as CSS `lookup()` icons and as item renderer images.
import ../../../src/nimui/containers/[list_view, table_view, tree_view]
import ../../../src/nimui/components/[button, canvas]
import ../../../src/nimui/styles/style_lookup_map
import ../../../src/nimui/data/data_source
from ../../../src/nimui/util/color as ucolor import nil
import ../view_registry
import ../custom
import ./util

proc sized(c: Component, w, h: float): Component =
  c.width = w
  c.height = h
  c

proc canvasIcons(root: Component) =
  let miniGraph = newMiniGraph()
  discard miniGraph.sized(50, 30)
  findAs[Button](root, "button1").behaviours.set("icon", toVariant(ComponentRoot(miniGraph)))

  let noise = newNoise()
  let redNoise = newNoise()
  redNoise.onlyReds = true
  let greenNoise = newNoise()
  greenNoise.onlyGreens = true
  for n in [noise, redNoise, greenNoise]: discard n.sized(30, 30)
  # so we can use them in css "lookups"
  let lookups = style_lookup_map.instance()
  lookups.set("noise", toVariant(ComponentRoot(noise)))
  lookups.set("red-noise", toVariant(ComponentRoot(redNoise)))
  lookups.set("green-noise", toVariant(ComponentRoot(greenNoise)))

  findAs[Button](root, "button2").invalidateComponentStyle()   # the css `lookup()`s above only exist now

  # draw olympic rings (badly)
  let rings = newCanvas()
  discard rings.sized(110, 50)
  let g = rings.graphics
  g.fillStyle(ucolor.fromString("#ffffff"), 0.0)
  for (col, x, y) in [("#407ec9", 20.0, 20.0), ("#000000", 55.0, 20.0), ("#d8414f", 90.0, 20.0),
                      ("#efb730", 38.0, 30.0), ("#4ea74f", 73.0, 30.0)]:
    g.strokeStyle(ucolor.fromString(col), 3)
    g.circle(x, y, 14)
  findAs[Button](root, "olympicButton").behaviours.set("icon", toVariant(ComponentRoot(rings)))

  let smallGraph = newMiniGraph()
  discard smallGraph.sized(16, 16)
  let lv1 = findAs[ListView](root, "listview1")
  for i in 1 .. 8:
    discard lv1.dataSource.add(obj({"text": v("CPU " & $i), "icon": toVariant(ComponentRoot(smallGraph))}))

  let wideGraph = newMiniGraph()
  discard wideGraph.sized(50, 16)
  let lv2 = findAs[ListView](root, "listview2")
  let tv = findAs[TableView](root, "tableview1")
  for i in 1 .. 8:
    discard lv2.dataSource.add(obj({"name": v("CPU " & $i), "graph": toVariant(ComponentRoot(wideGraph))}))
    discard tv.dataSource.add(obj({"name": v("CPU " & $i), "graph": toVariant(ComponentRoot(wideGraph))}))

  let tree = findAs[TreeView](root, "treeview1")
  let groupA = tree.addNode(obj({"text": v("Group A")}))
  groupA.expanded = true
  discard groupA.addNode(obj({"name": v("CPU 1"), "checked": v(true), "graph": toVariant(ComponentRoot(wideGraph))}))
  discard groupA.addNode(obj({"name": v("CPU 2"), "checked": v(true), "graph": toVariant(ComponentRoot(wideGraph))}))
  let groupB = tree.addNode(obj({"text": v("Group A")}))
  groupB.expanded = true
  discard groupB.addNode(obj({"name": v("CPU 3"), "checked": v(true), "graph": toVariant(ComponentRoot(wideGraph))}))
  discard groupB.addNode(obj({"name": v("CPU 4"), "checked": v(true), "graph": toVariant(ComponentRoot(wideGraph))}))

proc registerCanvasIconViews*() =
  registerView("CanvasAsIconsView", canvasIcons)
