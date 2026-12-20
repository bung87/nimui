import std/times
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/runtime_component_builder
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/screen_impl
applyCurrentTheme()
let scr = screen.instance()
scr.width = 420; scr.height = 480
let sv = fromString("""<scrollview id="sv" width="200" height="100"><vbox><label text="a"/><label text="b"/><label text="c"/><label text="d"/><label text="e"/><label text="f"/><label text="g"/><label text="h"/><label text="i"/><label text="j"/></vbox></scrollview>""")
discard scr.addComponent(sv)
for _ in 0 ..< 5: settle()
stderr.writeLine "added; removing"
discard scr.removeComponent(sv)
stderr.writeLine "removed"
for _ in 0 ..< 5: settle()
stderr.writeLine "settled"
echo "ok    scrollview with scrollbars can be removed (no hang)"
echo "failures: 0"
