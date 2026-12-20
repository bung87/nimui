## Accessibility semantics for the DOM backend: roles and states derived from the widget type, so screen
## readers and browser tooling see buttons, checkboxes, sliders, lists... (the pixie backend has no equivalent).
import std/strutils
import std/dom except Window
import ../../../core/component
import ../../../components/button
import ../../../components/check_box
import ../../../components/option_box
import ../../../components/switch
import ../../../components/slider
import ../../../components/progress
import ../../../containers/list_view
import ../../../containers/table_view
import ../../../containers/windows/window
import ../../web/dom_util

proc ariaMayApply*(c: Component): bool =
  c of OptionBox or c of CheckBox or c of Switch or c of Button or c of Slider or c of Progress or
    c of TableView or c of ListView or c of Window

type AriaSig* = object
  ## cheap per-frame change detector for the aria state (no strings are built unless it changed)
  ready*: bool
  kind*, flags*: int
  n1*, n2*, n3*: float
  text*: string

proc ariaSigUpdate*(sg: var AriaSig, c: Component): bool =
  ## true when the aria-relevant state differs from the last call (the signature is updated in place)
  var kind, flags = 0
  var n1, n2, n3 = 0.0
  var text = ""
  if c of OptionBox: kind = 1; flags = int(OptionBox(c).selected); text = c.text
  elif c of CheckBox: kind = 2; flags = int(CheckBox(c).selected); text = c.text
  elif c of Switch: kind = 3; flags = int(Switch(c).selected); text = c.text
  elif c of Button:
    kind = 4; text = c.text
    if Button(c).toggle: flags = 1 + int(Button(c).selected)
  elif c of Slider:
    let sl = Slider(c)
    kind = 5; n1 = float(sl.pos); n2 = float(sl.min); n3 = float(sl.max)
  elif c of Progress:
    kind = 6; flags = int(Progress(c).isIndeterminate)
    if flags == 0: n1 = float(Progress(c).pos)
  elif c of TableView: kind = 7
  elif c of ListView: kind = 8
  elif c of Window: kind = 9; text = Window(c).title
  if c.hasClass("disabled"): flags += 16      # (the `disabled` property is this class; reading it through the behaviour allocates a Variant per call)
  if sg.ready and sg.kind == kind and sg.flags == flags and sg.n1 == n1 and sg.n2 == n2 and sg.n3 == n3 and sg.text == text:
    return false
  sg.ready = true; sg.kind = kind; sg.flags = flags; sg.n1 = n1; sg.n2 = n2; sg.n3 = n3; sg.text = text
  true

proc ariaKey*(c: Component): string =
  ## role + states as one comparable string (cheap to build, applied only when it changes)
  var role = ""
  var attrs: seq[(string, string)]
  if c of OptionBox:
    role = "radio"; attrs.add ("aria-checked", $OptionBox(c).selected)
  elif c of CheckBox:
    role = "checkbox"; attrs.add ("aria-checked", $CheckBox(c).selected)
  elif c of Switch:
    role = "switch"; attrs.add ("aria-checked", $Switch(c).selected)
  elif c of Button:
    role = "button"
    if Button(c).toggle: attrs.add ("aria-pressed", $Button(c).selected)
  elif c of Slider:
    let s = Slider(c)
    role = "slider"
    attrs.add ("aria-valuenow", $s.pos); attrs.add ("aria-valuemin", $s.min); attrs.add ("aria-valuemax", $s.max)
  elif c of Progress:
    role = "progressbar"
    if not Progress(c).isIndeterminate: attrs.add ("aria-valuenow", $Progress(c).pos)   # WAI-ARIA: omitted while indeterminate
  elif c of TableView: role = "table"
  elif c of ListView: role = "listbox"
  elif c of Window:
    role = "dialog"
    attrs.add ("aria-label", Window(c).title)
  if role.len == 0: return ""
  if role in ["button", "checkbox", "radio", "switch"]:
    let t = c.text
    if t.len > 0: attrs.add ("aria-label", t)
    elif role == "button": return ""      # unlabeled buttons are internal parts (slider thumbs, scroll arrows)
  if c.disabled: attrs.add ("aria-disabled", "true")
  result = "role=" & role
  for (k, v) in attrs: result.add "\n" & k & "=" & v

proc applyAria*(el: Element, key: var string, c: Component) =
  let k = ariaKey(c)
  if k == key: return
  # diff against the previous key: touch only attributes that were removed or changed
  # (a moving progress/slider value used to remove and re-add `role` etc. on every change)
  let oldLines = if key.len > 0: key.split('\n') else: @[]
  let newLines = if k.len > 0: k.split('\n') else: @[]
  for line in oldLines:
    let name = line.split('=')[0]
    var kept = false
    for nl in newLines:
      if nl.split('=')[0] == name: kept = true; break
    if not kept: el.removeAttribute(cstring(name))
  for line in newLines:
    if line notin oldLines:
      let eq = line.find('=')
      el.setAttr(cstring(line[0 ..< eq]), cstring(line[eq + 1 .. ^1]))
  key = k
