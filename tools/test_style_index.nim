## the indexed rule lookup (StyleSheet.buildStyleFor) must give exactly the same style as scanning every rule
import std/[strutils, os]
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/toolkit
import ../src/nimui/styles/composite_style_sheet
import ../src/nimui/styles/style_sheet
import ../src/nimui/styles/style
import ../src/nimui/runtime_component_builder
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/screen_impl
applyCurrentTheme()
var failures = 0
proc noAddr(s: string): string =
  ## drops the addresses `repr` prints for refs
  var i = 0
  while i < s.len:
    if s[i] == '0' and i + 1 < s.len and s[i + 1] == 'x':
      i += 2
      while i < s.len and s[i] in HexDigits: inc i
    else:
      result.add s[i]
      inc i
var compared = 0
let scr = screen.instance()
scr.width = 900; scr.height = 700
let sheets = toolkit.styleSheet().styleSheets
proc walk(c: Component) =
  var sa = newStyle()
  var sb = newStyle()
  for sh in sheets:
    sa = sh.buildStyleFor(c, sa)
    sb = sh.buildStyleForLinear(c, sb)
  # refs print their addresses: compare the structure only
  let a = noAddr(repr(sa))
  let b = noAddr(repr(sb))
  inc compared
  # the composite's style sharing cache: first call (miss), second call (hit), and with a pseudo class
  let comp = toolkit.styleSheet()
  let c1 = noAddr(repr(comp.buildStyleFor(c)))
  let c2 = noAddr(repr(comp.buildStyleFor(c)))
  if c1 != b or c2 != b:
    inc failures
    if failures < 5: echo "FAIL  cached style differs for ", c.nodeName, " id=", c.id
  c.addClass(":hover", false)
  var sh = newStyle()
  for shs in sheets: sh = shs.buildStyleForLinear(c, sh)
  if noAddr(repr(comp.buildStyleFor(c))) != noAddr(repr(sh)):
    inc failures
    if failures < 5: echo "FAIL  cached :hover style differs for ", c.nodeName
  c.removeClass(":hover", false)
  if a != b:
    inc failures
    if failures < 5: echo "FAIL  style differs for ", c.nodeName, " id=", c.id, " classes=", c.classes
  for ch in c.childComponents: walk(ch)
const uis = [
  """<vbox><button text="a"/><button id="x" text="b" styleName="rounded"/><checkbox text="c" selected="true"/><optionbox text="o"/>
  <textfield text="t"/><textarea text="x"/><dropdown text="d"/><slider/><progress pos="40"/><label text="l"/><switch/><stepper/>
  <listview width="150" height="100"><data><item text="i"/><item text="j"/></data></listview>
  <tabview width="200" height="100"><box text="T1"><label text="in"/></box><box text="T2"/></tabview>
  <accordion><vbox text="A"><label text="a"/></vbox></accordion><scrollview width="100" height="60"><label text="s"/></scrollview>
  <tableview width="200" height="100"><header><column id="c" text="C"/></header><data><item c="1"/></data></tableview>
  <treeview width="150" height="100"/><calendar/><menubar><menu text="m"><menuitem text="x"/></menu></menubar></vbox>""",
  """<hbox><section-header text="H"/><link text="l"/><image resource="haxeui-core/styles/default/haxeui_tiny.png"/><hslider/><vscroll/><buttonbar><button text="1"/><button text="2"/></buttonbar></hbox>"""]
for xml in uis:
  let root = fromString(xml)
  discard scr.addComponent(root)
  settle()
  walk(root)
echo "compared ", compared, " components"
if compared < 40: (echo "FAIL  too few components compared"; inc failures)
echo "failures: ", failures
