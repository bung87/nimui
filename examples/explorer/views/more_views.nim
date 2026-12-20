## Ports of ListViewComponentEventsView, DragManagerView, AnimatedDotsView, TodosView, BoxDataSourcesView.
import std/[random, strutils, options, algorithm]
import ../../../src/nimui/containers/list_view
import ../../../src/nimui/containers/box
import ../../../src/nimui/containers/button_bar
import ../../../src/nimui/components/check_box
import ../../../src/nimui/components/option_box
import ../../../src/nimui/components/drop_down
import ../../../src/nimui/components/text_field
import ../../../src/nimui/dragdrop/drag_manager
import ../../../src/nimui/dragdrop/drag_options
import ../../../src/nimui/events/item_event
import ../../../src/nimui/events/keyboard_event
import ../../../src/nimui/geom/rectangle
import ../../../src/nimui/data/data_source
import ../../../src/nimui/data/array_data_source
import ../../../src/nimui/constants/sort_direction
import ../view_registry
import ./util

# ------------------------------------------------------------------------ ListViewComponentEventsView
proc listViewComponentEvents(root: Component) =
  let logLabel = find(root, "log")
  proc line(kind: string, e: ItemEvent) =
    logLabel.behaviours.set("text", v(logLabel.text & kind & " > index: " & $e.itemIndex & ", component: " & e.source.id &
                                      ", value: " & e.source.value.toString() & "\n"))
  find(root, "lv1").registerEvent(EventItemComponentChangeEvent, proc(e: ItemEvent) = line("change", e))
  find(root, "lv1").registerEvent(EventItemComponentClickEvent, proc(e: ItemEvent) = line("click", e))

# --------------------------------------------------------------------------------------- DragManagerView
proc dragManagerDemo(root: Component) =
  var o2 = initDragOptions()
  o2.mouseTarget = find(root, "mouseTargetBox2")
  discard drag_manager.instance().registerDraggable(find(root, "box2"), o2)
  var o3 = initDragOptions()
  o3.dragBounds = newRectangle(0, 0, 600, 300)
  discard drag_manager.instance().registerDraggable(find(root, "box3"), o3)

# ---------------------------------------------------------------------------------------- AnimatedDots
var gDotIndex = 0

proc animatedDots(root: Component) =
  gDotIndex = 0
  let dots = find(root, "theDots")
  proc setDot(index: int) =
    dots.childComponents[gDotIndex].swapClass(":shrink", ":grow", true, true)
    gDotIndex = index
    dots.childComponents[gDotIndex].swapClass(":grow", ":shrink", true, true)
  root.onClick("buttonPrev", proc(e: MouseEvent) =
    setDot(if gDotIndex - 1 < 0: dots.childComponents.len - 1 else: gDotIndex - 1))
  root.onClick("buttonNext", proc(e: MouseEvent) =
    setDot(if gDotIndex + 1 > dots.childComponents.len - 1: 0 else: gDotIndex + 1))

# --------------------------------------------------------------------------------------------- Todos
proc todos(root: Component) =
  let todoList = ListView(find(root, "todoList"))
  let data = newArrayDataSource[Variant]()
  todoList.dataSource = data
  let active = find(root, "activeCountLabel")
  let clearLink = find(root, "clearCompletedLink")
  proc isDone(d: Variant): bool = d.getField("completed").toString() == "true"
  proc updateActiveCount() =
    let empty = (not data.hasFilter and data.size == 0)
    todoList.hidden = empty
    find(root, "optionsContainer").hidden = empty
    find(root, "pageBottom").hidden = empty
    var n = 0
    for i in 0 ..< data.size:
      if not isDone(data.getItem(i)): inc n
    active.behaviours.set("text", v($n & " item" & (if n == 1: "" else: "s") & " left"))
    clearLink.hidden = (n == data.size)
  data.onChange = updateActiveCount
  updateActiveCount()
  let input = find(root, "todoItem")
  input.registerEvent(EventKeyDown, proc(e: KeyboardEvent) =
    if e.keyCode == 13 and input.text != "":
      discard data.add(obj({"label": v(input.text), "completed": v(false)}))
      input.behaviours.set("text", v("")))
  todoList.registerEvent(EventItemComponentEvent, proc(e: ItemEvent) =
    if e.source.id == "delete": discard data.removeAt(e.itemIndex)
    elif e.source.id == "completed":
      if e.source.value.toString() == "true": e.target.addClass("completed", true, true)
      else: e.target.removeClass("completed", true, true))
  let bar = ButtonBar(find(root, "optionsButtonBar"))
  root.onChange("optionsButtonBar", proc(e: UIEvent) =
    case bar.selectedIndex
    of 0: data.clearFilter()
    of 1: data.applyFilter(proc(i: int, d: Variant): bool = not isDone(d))
    else: data.applyFilter(proc(i: int, d: Variant): bool = isDone(d)))
  root.onClick("clearCompletedLink", proc(e: MouseEvent) =
    var i = data.size - 1
    while i >= 0:
      if isDone(data.getItem(i)): discard data.removeAt(i)
      dec i)

# ------------------------------------------------------------------------------------ BoxDataSources
proc randomName(): string =
  for _ in 0 ..< 3: result.add char(ord('a') + rand(25))
  result[0] = result[0].toUpperAscii

proc boxDataSources(root: Component) =
  let boxes = ["theHBox", "theVBox", "theGrid"]
  let applies = ["applyToHBox", "applyToVBox", "applyToGrid"]
  proc selectedBoxes(): seq[Component] =
    for i in 0 ..< 3:
      if CheckBox(find(root, applies[i])).selected: result.add find(root, boxes[i])
  proc newItem(name: string): Variant =
    obj({"title": v(name), "subTitle": v(name & " item description"), "otherField": v($name[2] & $name[2] & $name[2])})
  root.onClick("addButton", proc(e: MouseEvent) =
    let name = randomName()
    for b in selectedBoxes(): discard b.dataSource.add(newItem(name)))
  root.onClick("removeButton", proc(e: MouseEvent) =
    for b in selectedBoxes():
      if b.dataSource.size > 0: discard b.dataSource.removeAt(b.dataSource.size - 1))
  root.onClick("editButton", proc(e: MouseEvent) =
    for b in selectedBoxes():
      if b.dataSource.size > 0:
        let n = rand(b.dataSource.size - 1)
        discard b.dataSource.updateItem(n, newItem(randomName()))
        b.invalidateComponentData())
  let filter = find(root, "filterField")
  root.onChange("filterField", proc(e: UIEvent) =
    let needle = filter.text.toLowerAscii()
    for b in selectedBoxes():
      b.dataSource.applyFilter(proc(i: int, d: Variant): bool = d.getField("title").toString().toLowerAscii().contains(needle)))
  proc applySort(_: UIEvent) =
    let sel = DropDown(find(root, "sortBySelector")).selectedItem
    if sel.isNull: return
    let field = sel.getField("text").toString()
    let desc = false
    for b in selectedBoxes():
      if field == "none": b.dataSource.sort(proc(a, c: Variant, d: SortDirection): int = 0)
      else:
        let f = field
        b.dataSource.sort(proc(a, c: Variant, d: SortDirection): int =
          let r = cmp(a.getField(f).toString(), c.getField(f).toString())
          if d == SortDirection.Ascending: r else: -r)
  root.onChange("sortBySelector", applySort)
  root.onChange("sortDirectionSelector", applySort)

proc registerMoreViews*() =
  registerView("ListViewComponentEventsView", listViewComponentEvents)
  registerView("DragManagerView", dragManagerDemo)
  registerView("AnimatedDotsView", animatedDots)
  registerView("TodosView", todos)
  registerView("BoxDataSourcesView", boxDataSources)
