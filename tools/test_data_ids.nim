## <data> items: id = tag name (Haxe DataSourceFactory.xml2Object); plain <item text=..> stay strings
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/containers/list_view
import ../src/nimui/data/data_source
import ../src/nimui/util/variant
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
let a = fromString("""<listview><data><item text="a"/><item text="b"/></data></listview>""")
let ds1 = ListView(a).dataSource
check "text items stay strings", ds1.size == 2 and ds1.getItem(0).toString == "a"
let b = fromString("""<listview><data><circle x="1" radius="5"/><line-to x="2"/><item id="custom" text="t"/></data></listview>""")
let ds2 = ListView(b).dataSource
check "id = tag name", ds2.getItem(0).getField("id").toString == "circle"
check "hyphenated tag", ds2.getItem(1).getField("id").toString == "line-to"
check "id attribute overrides", ds2.getItem(2).getField("id").toString == "custom"
check "attributes kept", ds2.getItem(0).getField("radius").toString == "5"
echo "failures: ", failures
