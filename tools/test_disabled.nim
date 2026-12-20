## `disabled` reaches the inner parts of composite components (Haxe disableInteractivity: counter based + recursive)
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/components/switch
import ../src/nimui/events/[ui_event, mouse_event]
import ../src/nimui/runtime_component_builder
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/screen_impl
applyCurrentTheme()
var failures = 0
proc check(name: string, ok: bool) =
  if ok: echo "PASS  ", name
  else:
    echo "FAIL  ", name
    inc failures
let scr = screen.instance()
scr.width = 400; scr.height = 200
let root = fromString("""<hbox><switch id="s" disabled="true"/><switch id="e"/><numberstepper id="n" disabled="true"/><box id="b"><button id="inner" text="x"/></box></hbox>""")
discard scr.addComponent(root)
settle()
proc allDisabled(c: Component): bool =
  if not c.hasClass(":disabled"): return false
  for ch in c.childComponents:
    if not allDisabled(ch): return false
  true
proc noneDisabled(c: Component): bool =
  if c.hasClass(":disabled"): return false
  for ch in c.childComponents:
    if not noneDisabled(ch): return false
  true
let s = findComponent[Switch](root, "s")
let e = findComponent[Switch](root, "e")
check "disabled switch: every inner part is :disabled", allDisabled(s)
check "enabled switch: nothing is :disabled", noneDisabled(e)
check "disabled numberstepper: inner buttons/textfield are :disabled", allDisabled(findComponent[Component](root, "n"))
# clicking the inner part of a disabled switch must not toggle it, an enabled one toggles
for ch in s.childComponents: ch.dispatch(newMouseEvent(EventClick))
for ch in e.childComponents: ch.dispatch(newMouseEvent(EventClick))
for ch in s.childComponents:
  for g in ch.childComponents: g.dispatch(newMouseEvent(EventClick))
check "disabled switch stays off after clicks", not s.selected
# enabling again: counter based, everything is enabled again
s.disabled = false
settle()
check "re-enabled switch: nothing is :disabled", noneDisabled(s)
# nesting: disabling the box disables the button; the button stays disabled until BOTH release it
let b = findComponent[Component](root, "b")
let inner = findComponent[Component](root, "inner")
inner.disabled = true
b.disabled = true
b.disabled = false
check "counter: button still disabled by its own flag", inner.hasClass(":disabled")
inner.disabled = false
check "counter: now enabled", not inner.hasClass(":disabled")
echo "failures: ", failures
