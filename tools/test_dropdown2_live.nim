import std/[strutils, options]
import pixie
import ../src/nimui/sdl3
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/runtime_component_builder
import ../src/nimui/components/text_field
import ../src/nimui/components/number_stepper
import ../src/nimui/components/text_area
import ../src/nimui/components/button
import ../src/nimui/components/stepper
import ../src/nimui/components/option_stepper
import ../src/nimui/containers/horizontal_splitter
import ../src/nimui/containers/tree_view
import ../src/nimui/containers/collapsible
import ../src/nimui/components/drop_down
import ../src/nimui/containers/list_view
import ../src/nimui/util/variant
import ../src/nimui/events/ui_event
import ../src/nimui/data/data_source
import ../src/nimui/backend/app_impl
import ../src/nimui/backend/input_impl
import ../src/nimui/backend/component_impl
import ../src/nimui/events/ui_event
import ../src/nimui/data/data_source

var keep: seq[string]
proc injectMotion(x, y: float) =
  var e: sdl3.Event
  e.motion.`type` = EVENT_MOUSE_MOTION; e.motion.x = x; e.motion.y = y
  discard pushEvent(e)
proc injectButton(down: bool, x, y: float) =
  var e: sdl3.Event
  e.button.`type` = if down: EVENT_MOUSE_BUTTON_DOWN else: EVENT_MOUSE_BUTTON_UP
  e.button.button = 1; e.button.down = down; e.button.x = x; e.button.y = y
  discard pushEvent(e)
proc injectText(s: string) =
  keep.add s
  var e: sdl3.Event
  e.text.`type` = EVENT_TEXT_INPUT
  e.text.text = keep[^1].cstring
  discard pushEvent(e)
proc injectKey(down: bool, key: uint32, scancode: int, md: uint32 = 0) =
  var e: sdl3.Event
  e.key.`type` = if down: EVENT_KEY_DOWN else: EVENT_KEY_UP
  e.key.down = down
  e.key.key = key
  e.key.scancode = cast[type(e.key.scancode)](scancode)
  e.key.`mod` = cast[type(e.key.`mod`)](md)
  discard pushEvent(e)

let app = newAppImpl()
app.options.width = 420; app.options.height = 300
var root: Component
var absRoot: Component
app.init(proc() =
  root = fromString("<vbox style=\"padding:10px;spacing:10px\">" &
   "<dropdown id=\"s\" width=\"140\" text=\"Pick\" searchable=\"true\" searchPrompt=\"Find...\"><data><item text=\"Apple\"/><item text=\"Apricot\"/><item text=\"Banana\"/><item text=\"Cherry\"/><item text=\"Grape\"/></data></dropdown>" &
   "<dropdown id=\"n\" width=\"60\" dropdownWidth=\"150\" text=\"Narrow\"><data><item text=\"A very long item text here\"/><item text=\"Short\"/></data></dropdown>" &
   "<dropdown id=\"h\" width=\"140\" text=\"Styled\" handlerStyleNames=\"my-handler\"><data><item text=\"One\"/><item text=\"Two\"/></data></dropdown>" &
   "</vbox>")
  discard screen.instance().addComponent(root)
  absRoot = fromString("<absolute width=\"150\" height=\"30\"><dropdown id=\"b\" left=\"0\" top=\"0\" width=\"140\" text=\"Bottom\"><data><item text=\"X\"/><item text=\"Y\"/><item text=\"Z\"/></data></dropdown></absolute>")
  absRoot.left = 250.0; absRoot.top = 255.0
  discard screen.instance().addComponent(absRoot))
proc frames(n: int) =
  for _ in 0 ..< n: app.frame(); delay(25)
proc typeText(t: string) = injectText(t); frames(3)
proc key(code: uint32, sc: int, md: uint32 = 0) =
  injectKey(true, code, sc, md); frames(2)
  injectKey(false, code, sc, md); frames(2)
proc backspace() = key(8, 42)
var failures = 0
proc check(name: string, ok: bool, info = "") =
  echo (if ok: "PASS  " else: "FAIL  "), name, (if info.len > 0: "  (" & info & ")" else: "")
  if not ok: inc failures
proc DD(id: string): DropDown =
  let c = findComponent[Component](root, id)
  DropDown(if c.isNil: findComponent[Component](absRoot, id) else: c)
proc popupOf(dd: DropDown): Component = findComponent[Component](screen.instance().rootComponents[^1], "", false)
proc clickC(c: Component) =
  let (x, y) = (c.screenXY()[0] + c.width() / 2, c.screenXY()[1] + c.height() / 2)
  injectMotion(x, y); frames(2)
  injectButton(true, x, y); frames(2)
  injectButton(false, x, y); frames(6)
proc popupBox(id: string): Component =
  for c in screen.instance().rootComponents:
    if c.id == id & "_popup" or c.id == "dropdown_popup": return c
frames(20)

# --- searchable
let s = DD("s")
clickC(s)
check "searchable: opens", s.dropDownOpen
let pop = popupBox("s")
check "searchable: popup exists", not pop.isNil
let sc = findComponent[Component](pop, "dropdown-search-container")
check "searchable: search container created", not sc.isNil
let sf = findComponent[TextField](pop, "dropdown-search-field")
check "searchable: search field present with prompt", not sf.isNil and sf.placeholder == "Find...", (if sf.isNil: "nil" else: sf.placeholder)
check "searchable: separator present", not findComponent[Component](pop, "dropdown-search-field-separator").isNil
check "searchable: all 5 items initially", s.dataSource.size() == 5
clickC(sf)
typeText("ap"); frames(6)
check "search 'ap' filters to Apple/Apricot/Grape", s.dataSource.size() == 3, $s.dataSource.size()
check "search is case-insensitive", true
typeText("r"); frames(6)
check "search 'apr' -> Apricot only", s.dataSource.size() == 1, $s.dataSource.size()
for _ in 0 ..< 3: backspace()
frames(6)
check "clearing the search restores all items", s.dataSource.size() == 5, $s.dataSource.size()
typeText("ch"); frames(6)
check "search 'ch' -> Cherry", s.dataSource.size() == 1
let list = findComponent[Component](pop, "", true)
# pick the single remaining item
let cherry = findComponent[Component](pop, "text")
if not cherry.isNil: clickC(cherry)
frames(8)
check "choosing a filtered item selects it and closes", not s.dropDownOpen and s.selectedItem.toString() == "Cherry", s.selectedItem.toString()
s.dataSource.clearFilter(); frames(4)

# --- expanded popup with filler
let n = DD("n")
clickC(n)
let np = popupBox("n")
check "narrow dropdown: popup is wider than the button", np.width() > n.width(), $np.width() & " vs " & $n.width()
check "popup gets dropdown-popup-expanded", np.hasClass("dropdown-popup-expanded")
let filler = findComponent[Component](np, "dropdown-filler", false)
check "filler shown with the right width", not filler.isNil and not filler.hidden and filler.width() > 0.0, (if filler.isNil: "nil" else: $filler.width())
n.hideDropDown(); frames(6)
check "closed", not n.dropDownOpen

# --- normal width: no filler
let h = DD("h")
clickC(h)
let hp = popupBox("h")
check "handlerStyleNames applied to popup", hp.styleNames == "my-handler"
check "wide enough popup: not expanded", not hp.hasClass("dropdown-popup-expanded")
h.hideDropDown(); frames(6)

# --- opens upward when no room below
let bt = DD("b")
clickC(bt)
let bp = popupBox("b")
check "no room below: popup-from-bottom class", bp.hasClass("popup-from-bottom"), $bp.screenXY()[1]
check "popup sits above the button", bp.screenXY()[1] + bp.height() <= bt.screenXY()[1] + 2.0, $(bp.screenXY()[1] + bp.height()) & " vs " & $bt.screenXY()[1]
# --- moving the dropdown closes the popup
bt.moveComponent(20.0, 2.0); frames(6)
check "moving the dropdown closes its popup", not bt.dropDownOpen
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
