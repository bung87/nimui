## Port of views/MainView.hx + views/ViewManager.hx: navigation tree on the right, the selected view and its
## "code" tabs on the left, a log pane.
import std/[options, strutils, tables]
import ../../src/nimui/core/component
import ../../src/nimui/core/screen
import ../../src/nimui/runtime_component_builder
import ../../src/nimui/util/variant
import ../../src/nimui/containers/box
import ../../src/nimui/containers/scroll_view
import ../../src/nimui/containers/tab_view
import ../../src/nimui/containers/tree_view
import ../../src/nimui/containers/tree_view_node
import ../../src/nimui/components/image
import ../../src/nimui/components/switch
import ../../src/nimui/backend/toolkit_init
import ../../src/nimui/components/text_area
import ../../src/nimui/components/text_styling
import ../../src/nimui/util/syntax_highlight
from ../../src/nimui/toolkit import nil
import ../../src/nimui/events/ui_event
import ../../src/nimui/call_later
import ../../src/nimui/util/log
import ./view_info
import ./view_table
import ./view_registry
import ./data
import ./logger

type Shell* = ref object
  root*: Component
  mainTabs: TabView
  mainTree: TreeView
  current: Component
  currentBehaviour: ViewBehaviour

proc iconForExtension(ext: string): string =
  case ext
  of "xml": "icons/svg/file-xml.svg"
  of "hx", "haxe", "nim": "icons/svg/file-text.svg"
  of "css": "icons/svg/file-text.svg"
  of "png": "icons/svg/file-image.svg"
  else: "icons/svg/file-unknown.svg"

proc labelOf(file: string): string =
  result = file
  for p in ["src/fakedata/", "src/views/", "fakeemployeeapp/", "src/custom/", "src/windows/", "views/", "css/", "images/", "locales/"]:
    result = result.replace(p, "")

proc createRelevantFileView(self: Shell, fileName: string) =
  # the original lists Haxe classes: the matching Nim code (cut out of the real sources) is shown instead
  var file = fileName
  if file.endsWith(".hx"):
    file = file[0 ..< file.len - 3] & ".nim"
    if not hasResourceText(file): return          # a view without code-behind: just its xml
  let ext = file.split('.')[^1]
  let page = newBox()
  page.text = labelOf(file)
  page.behaviours.set("icon", toVariant(iconForExtension(ext)))
  page.percentWidth = some(100.0)
  page.percentHeight = some(100.0)
  if ext in ["nim", "xml", "css", "properties"]:
    let editor = newTextArea()
    editor.percentWidth = some(100.0)
    editor.percentHeight = some(100.0)
    editor.behaviours.set("readOnly", toVariant(true))
    editor.addClass("code-editor")
    let code = resourceText(file)
    editor.behaviours.set("text", toVariant(code))
    # syntax highlighting (styled spans); the colours follow the theme the page was built under
    editor.setStyleSpans(highlight(code, ext, if toolkit.theme() == "dark": darkTheme else: lightTheme))
    discard page.addComponent(editor)
  elif ext in ["png", "jpg"]:
    let holder = newBox()
    holder.percentWidth = some(100.0)
    holder.percentHeight = some(100.0)
    let img = newImage()
    img.verticalAlign = "center"
    img.horizontalAlign = "center"
    img.behaviours.set("resource", toVariant(file))
    discard holder.addComponent(img)
    discard page.addComponent(holder)
  discard self.mainTabs.addComponent(page)

proc showView*(self: Shell, info: ViewInfo) =
  while self.mainTabs.pageCount > 0: self.mainTabs.removePage(self.mainTabs.pageCount - 1)
  let container = newBox()
  container.percentWidth = some(100.0)
  container.percentHeight = some(100.0)
  container.addClass("view-container")
  container.text = info.title
  container.behaviours.set("icon", toVariant(info.smallIcon))
  let sv = newScrollView()
  sv.addClass("view-container-scrollview")
  sv.percentWidth = some(100.0)
  sv.percentHeight = some(100.0)
  sv.percentContentWidth = 100.0
  discard container.addComponent(sv)

  var view: Component = nil
  if info.xml.len > 0 and hasResourceText(info.xml):
    view = fromString(resourceText(info.xml))
  if view.isNil:
    view = newBox()
    discard view.addComponent(fromString("<label text=\"(" & info.viewClass & " has no XML)\"/>"))
  view.percentWidth = some(100.0)
  if view.percentHeight.isSome and view.percentHeight.get() == 100.0:
    sv.percentContentHeight = 100.0
  if view.hasClass("default-background"):
    sv.addClass("default-background")
    container.addClass("default-background")
  discard sv.addComponent(view)
  sv.addClass("borderless")
  discard self.mainTabs.addComponent(container)
  self.mainTabs.pageIndex = 0
  for f in info.relevantFiles: self.createRelevantFileView(f)
  logger.clear()

  if not self.current.isNil and not self.currentBehaviour.hidden.isNil:
    self.currentBehaviour.hidden(self.current)
  self.current = view
  self.currentBehaviour = behaviourOf(info.viewClass)
  try:
    if not self.currentBehaviour.setup.isNil: self.currentBehaviour.setup(view)
    if not self.currentBehaviour.shown.isNil: self.currentBehaviour.shown(view)
  except CatchableError as e:
    logWarn "view " & info.viewClass & " setup failed: " & e.msg

proc nodeData(title, icon: string, viewIndex: int): Variant =
  var d = newVariant()
  d.setField("text", toVariant(title))
  if icon.len > 0: d.setField("icon", toVariant(icon))
  d.setField("viewIndex", toVariant(viewIndex))
  d

proc populateMainTree(self: Shell, selectFirst: bool) =
  var groups: seq[string]
  for v in viewList:
    if v.subGroup.len == 0 and v.group notin groups: groups.add v.group
  var first: TreeViewNode = nil
  for g in groups:
    let groupNode = self.mainTree.addNode(nodeData(g, "", -1))
    groupNode.behaviours.set("expanded", toVariant(true))
    for i, item in viewList:
      if item.group != g or item.subGroup.len > 0: continue
      let itemNode = groupNode.addNode(nodeData(item.title, item.smallIcon, i))
      if first.isNil: first = itemNode
      for j, sub in viewList:
        if sub.subGroup == item.title:
          discard itemNode.addNode(nodeData(sub.title, sub.smallIcon, j))
  let shell = self
  let target = first
  if selectFirst: callLater(proc() = shell.mainTree.selectedNode = target)

proc currentView*(self: Shell): Component = self.current

proc showViewByIndex*(self: Shell, index: int) =
  if index in 0 ..< viewList.len: self.showView(viewList[index])

proc buildShell*(selectFirst = true): Shell =
  result = Shell()
  result.root = fromString(resourceText("main.xml"))
  result.mainTabs = TabView(findComponent[Component](result.root, "mainTabs", recursive = true))
  result.mainTree = TreeView(findComponent[Component](result.root, "mainTree", recursive = true))
  logger.logData = findComponent[Component](result.root, "logData", recursive = true)
  let shell = result
  let themeSwitch = findComponent[Switch](result.root, "themeSwitch", recursive = true)
  if not themeSwitch.isNil:
    themeSwitch.registerEvent(EventChange, proc(e: UIEvent) =
      changeTheme(if themeSwitch.selected: "dark" else: "default"))
  result.mainTree.registerEvent(EventChange, proc(e: UIEvent) =
    let node = shell.mainTree.selectedNode
    if node.isNil: return
    let idx = node.data.getField("viewIndex")
    if idx.isNull or idx.toInt() < 0: return
    shell.showView(viewList[idx.toInt()]))
  result.populateMainTree(selectFirst)
