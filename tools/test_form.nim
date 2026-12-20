## Form: columns attribute, grid arrangement, submit/validation flow
import std/[os, options]
import pixie except Image
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/runtime_component_builder
import ../src/nimui/containers/form
import ../src/nimui/components/text_field
import ../src/nimui/events/ui_event
import ../src/nimui/events/validator_event
import ../src/nimui/validators/validators
import ../src/nimui/validators/required_validator
import ../src/nimui/core/interactive_component
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/screen_impl

var failures = 0
proc check(n: string, ok: bool, info = "") =
  if not ok: inc failures; echo "FAIL  ", n, "  ", info
  else: echo "ok    ", n

applyCurrentTheme()
let scr = screen.instance()
scr.width = 420; scr.height = 200
let root = fromString("""<form id="f" columns="4" style="spacing:8px">
  <label text="First"/><textfield id="a" width="90"/><label text="Last"/><textfield id="b" width="90"/>
  <label text="Email"/><textfield id="c" width="90"/><label text="City"/><textfield id="d" width="90"/>
</form>""")
discard scr.addComponent(root)
for _ in 0 ..< 3: settle()
let f = Form(root)
check "columns=4 applied", f.columns == 4, $f.columns
let a = findComponent[TextField](root, "a")
let b = findComponent[TextField](root, "b")
let c = findComponent[TextField](root, "c")
check "row 1: b right of a", b.left > a.left + a.width()
check "row 2 starts at col 0", c.left == a.left and c.top > a.top
check "row aligned", a.top == b.top

var started, submitted, invalid, valid = 0
f.registerEvent(EventSubmitStart, proc(e: UIEvent) = inc started)
f.registerEvent(EventSubmit, proc(e: UIEvent) = inc submitted)
f.registerEvent(EventInvalidData, proc(e: ValidatorEvent) = inc invalid)
f.registerEvent(EventValidData, proc(e: ValidatorEvent) = inc valid)
let v = newValidators(a); v.add(newRequiredValidator()); a.validators = v
f.submit()
check "submit start fired", started == 1
check "invalid data fired", invalid == 1, $invalid
check "submit cancelled when invalid", submitted == 0, $submitted
a.text = "x"
f.submit()
check "valid data fired", valid == 1
check "submit delivered when valid", submitted == 1, $submitted
check "invalidFields empty", f.invalidFields.len == 0

let img = newImage(420, 200)
renderScreen(img)
img.writeFile(paramStr(1))
echo "failures: ", failures
