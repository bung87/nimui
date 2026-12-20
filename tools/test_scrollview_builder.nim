import std/[options, strutils]
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/runtime_component_builder
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/screen_impl
import ../src/nimui/containers/scroll_view
import ../src/nimui/components/label
import ../src/nimui/components/vertical_scroll
import ../src/nimui/constants/scroll_mode
applyCurrentTheme()
let scr = screen.instance()
scr.width = 420; scr.height = 480
var failures = 0
proc check(ok: bool, name: string) =
  if ok: echo "ok    ", name
  else: echo "FAIL  ", name; inc failures
proc sett() =
  for _ in 0 ..< 6: settle()

# --- addComponentAt / index / removeAll go to contents --------------------
let sv = ScrollView(fromString("""<scrollview id="sv" width="200" height="100"><label text="a"/><label text="b"/></scrollview>"""))
discard scr.addComponent(sv); sett()
let contents = findComponent[Component](sv, "scrollview-contents", recursive = false)
check(not contents.isNil, "contents box exists")
check(sv.numComponents == 2, "numComponents counts contents children (" & $sv.numComponents & ")")
let lx = newLabel(); lx.text = "x"
discard sv.addComponentAt(lx, 0); sett()
check(sv.getComponentIndex(lx) == 0, "addComponentAt inserts into contents at 0")
check(lx.parentComponent == contents, "addComponentAt parent is the contents box")
check(sv.getComponentAt(0) == Component(lx), "getComponentAt routed to contents")
sv.setComponentIndex(lx, 2); sett()
check(sv.getComponentIndex(lx) == 2, "setComponentIndex routed to contents")
discard sv.removeComponentAt(2); sett()
check(sv.numComponents == 2, "removeComponentAt removes from contents")
sv.removeAllComponents(); sett()
check(sv.numComponents == 0, "removeAllComponents empties contents")
check(not findComponent[Component](sv, "scrollview-contents", recursive = false).isNil, "contents box survives removeAllComponents")

# --- emptyContentsText ----------------------------------------------------
let sv2 = ScrollView(fromString("""<scrollview id="sv2" width="200" height="100" emptyContentsText="Nothing here"></scrollview>"""))
discard scr.addComponent(sv2); sett()
let ec = sv2.emptyContentsComponent
check(not ec.isNil and ec of Label, "emptyContentsText creates a Label")
check(not ec.isNil and ec.text == "Nothing here", "empty label text")
check(not ec.isNil and not ec.hidden, "empty label visible while empty")
check(not ec.isNil and ec.parentComponent == Component(sv2), "empty label is a direct child of the scrollview")
let l1 = newLabel(); l1.text = "item"
discard sv2.addComponent(l1); sett()
check(ec.hidden, "empty label hidden once content is added")
discard sv2.removeComponent(l1); sett()
check(not ec.hidden, "empty label shown again after content removed")
sv2.emptyContentsText = "Changed"; sett()
check(ec.text == "Changed", "emptyContentsText update propagates")

# --- empty contents component from XML child ------------------------------
let sv3 = ScrollView(fromString("""<scrollview id="sv3" width="200" height="100"><label id="emptyContentsComponent" text="EMPTY"/></scrollview>"""))
discard scr.addComponent(sv3); sett()
check(not sv3.emptyContentsComponent.isNil and sv3.emptyContentsComponent.text == "EMPTY", "XML emptyContentsComponent child captured")
check(sv3.numComponents == 0, "XML emptyContentsComponent is not counted as content")
check(not sv3.emptyContentsComponent.hidden, "XML empty component visible when no content")
discard sv3.addComponent(newLabel()); sett()
check(sv3.emptyContentsComponent.hidden, "XML empty component hidden when content added")

# --- nested box forwarding ------------------------------------------------
let sv4 = ScrollView(fromString("""<scrollview id="sv4" width="200" height="100" emptyContentsText="E"><vbox id="inner"/></scrollview>"""))
discard scr.addComponent(sv4); sett()
let inner = findComponent[Component](sv4, "inner", recursive = true)
check(not sv4.emptyContentsComponent.isNil and not sv4.emptyContentsComponent.hidden, "empty shown while nested box is empty")
discard inner.addComponent(newLabel()); sett()
check(sv4.emptyContentsComponent.hidden, "nested box COMPONENT_ADDED re-evaluates empty state")
inner.removeAllComponents(); sett()
check(not sv4.emptyContentsComponent.hidden, "nested box COMPONENT_REMOVED re-evaluates empty state")

# --- hybrid scrollbar offsets --------------------------------------------
proc tall(mode: string): ScrollView =
  var items = ""
  for i in 0 ..< 12: items &= "<label text=\"row " & $i & "\"/>"
  result = ScrollView(fromString("<scrollview width=\"200\" height=\"100\" scrollMode=\"" & mode &
    "\" style=\"border:2px solid #ff0000;\"><vbox>" & items & "</vbox></scrollview>"))
  discard scr.addComponent(result); sett()
let dv = tall("default")
let hv = tall("hybrid")
let dvs = findComponent[Component](dv, "scrollview-vscroll", recursive = false)
let hvs = findComponent[Component](hv, "scrollview-vscroll", recursive = false)
check(not dvs.isNil and not hvs.isNil, "both have a vscroll")
if not dvs.isNil and not hvs.isNil:
  echo "      default vscroll at ", dvs.left, ",", dvs.top, "  hybrid at ", hvs.left, ",", hvs.top
  check(hvs.left == dvs.left - 2.0, "hybrid vscroll x shifted by border size")
  check(hvs.top == dvs.top - 2.0, "hybrid vscroll y shifted by border size")

# --- fixed contentWidth creates the scrollbar while the view is not attached yet (used to loop forever)
let svw = ScrollView(fromString("""<scrollview width="260" height="90" contentWidth="400"><vbox><label text="r1"/><label text="r2"/></vbox></scrollview>"""))
discard scr.addComponent(svw); sett()
check(not findComponent[Component](svw, "scrollview-hscroll", recursive = false).isNil, "fixed contentWidth: horizontal scrollbar created")
check(findComponent[Component](svw, "scrollview-contents", recursive = false).width() == 400.0, "fixed contentWidth: contents width kept")
echo "failures: ", failures
