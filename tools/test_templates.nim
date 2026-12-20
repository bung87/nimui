## `<item-renderer>` templates in lists + `value` mapping of toggle widgets + XML data type conversion
import std/[options, strutils]
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/runtime_component_builder
import ../src/nimui/containers/list_view
import ../src/nimui/components/check_box
import ../src/nimui/components/switch
import ../src/nimui/components/option_box
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/screen_impl
var failures = 0
proc check(n: string, ok: bool, info = "") =
  if not ok: inc failures; echo "FAIL  ", n, "  ", info
  else: echo "ok    ", n
applyCurrentTheme()
let scr = screen.instance()
scr.width = 400; scr.height = 300
let root = fromString("""<vbox style="padding:10px;spacing:8px">
<listview id="lv" width="220" height="150"><item-renderer><hbox width="100%"><label id="name" width="100%"/><checkbox id="flag"/></hbox></item-renderer>
<data><item name="Alpha" flag="true"/><item name="Beta" flag="false"/><item name="Gamma" flag="true"/></data></listview>
<checkbox id="c1" value="true"/><checkbox id="c2"/><switch id="s1" value="true"/><optionbox id="o1" value="true"/>
</vbox>""")
discard scr.addComponent(root)
for _ in 0 ..< 5: settle()
let lv = findComponent[ListView](root, "lv")
var rows: seq[Component]
for ch in findComponent[Component](lv, "scrollview-contents").childComponents:
  rows.add ch
check "three rows created from the template", rows.len == 3, $rows.len
check "rows are not the default BasicItemRenderer", rows.len > 0 and rows[0].nodeName == "itemrenderer", (if rows.len > 0: rows[0].nodeName else: "")
check "label bound from item.name", rows.len == 3 and findComponent[Component](rows[0], "name").text == "Alpha" and findComponent[Component](rows[2], "name").text == "Gamma"
check "bool field true -> checked", rows.len == 3 and findComponent[CheckBox](rows[0], "flag").selected
check "bool field false -> unchecked", rows.len == 3 and not findComponent[CheckBox](rows[1], "flag").selected
check "rows fill the list width", rows.len == 3 and abs(rows[0].width() - 218.0) < 6.0, (if rows.len > 0: $rows[0].width() else: "")
check "checkbox value=true is selected", findComponent[CheckBox](root, "c1").selected
check "checkbox value default off", not findComponent[CheckBox](root, "c2").selected
check "switch value=true is selected", findComponent[Switch](root, "s1").selected
check "optionbox value=true is selected", findComponent[OptionBox](root, "o1").selected
findComponent[CheckBox](root, "c2").value = toVariant(true)
for _ in 0 ..< 3: settle()
check "setting value selects", findComponent[CheckBox](root, "c2").selected
echo "failures: ", failures
