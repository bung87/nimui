## headless: styled spans reach the native text renderer (colours per run, background, selection untouched)
import std/[os, strutils]
import pixie
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/runtime_component_builder
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/screen_impl
import ../src/nimui/styles/composite_style_sheet
import ../src/nimui/components/text_area
import ../src/nimui/components/text_styling
import ../src/nimui/util/syntax_highlight

var failures = 0
proc check(name: string, ok: bool, info = "") =
  echo (if ok: "PASS  " else: "FAIL  "), name, (if info.len > 0: "  (" & info & ")" else: "")
  if not ok: inc failures

applyCurrentTheme()
let scr = screen.instance()
scr.width = 460; scr.height = 200
let root = fromString("""<vbox width="460" height="200" style="padding:8px;"><textarea id="ta" width="100%" height="180" readOnly="true" style="font-name:monospace;font-size:14px;"/></vbox>""")
discard scr.addComponent(root)
settle()
let ta = findComponent[TextArea](root, "ta")
let src = "proc add(a, b: int): int =\n  # sum\n  result = a + 42 & \"x\"\nlet T = 1"
ta.text = src
settle()
proc shot(path: string): Image =
  settle()
  let img = newImage(460, 200)
  renderScreen(img)
  if path.len > 0: img.writeFile(path)
  img
proc near(img: Image, rgb: int, tol = 40): int =
  let r = (rgb shr 16) and 0xFF; let g = (rgb shr 8) and 0xFF; let b = rgb and 0xFF
  for p in img.data:
    if abs(int(p.r) - r) <= tol and abs(int(p.g) - g) <= tol and abs(int(p.b) - b) <= tol and p.a > 200: inc result
let plain = shot("")
check "no spans: no keyword-blue pixels", plain.near(lightTheme.keyword) < 5, $plain.near(lightTheme.keyword)
ta.setStyleSpans(highlight(src, "nim"))
let styled = shot("/tmp/spans_native.png")
check "keyword colour drawn", styled.near(lightTheme.keyword) > 40, $styled.near(lightTheme.keyword)
check "string colour drawn", styled.near(lightTheme.str) > 5, $styled.near(lightTheme.str)
check "comment colour drawn", styled.near(lightTheme.comment, 12) > 20, $styled.near(lightTheme.comment, 12)
check "number colour drawn", styled.near(lightTheme.number) > 5, $styled.near(lightTheme.number)
check "type colour drawn", styled.near(lightTheme.typeName) > 5, $styled.near(lightTheme.typeName)
ta.clearStyleSpans()
let cleared = shot("")
check "cleared spans: back to plain", cleared.near(lightTheme.keyword) < 5
# a span background
ta.setStyleSpans(@[newSpan(0, 4, 0xFFFFFF, 0xCC0000)])
let bgImg = shot("/tmp/spans_bg.png")
check "span background fills the run", bgImg.near(0xCC0000, 10) > 200, $bgImg.near(0xCC0000, 10)
# malformed spans (overlap, past the end, negative start) must not hang or crash
ta.setStyleSpans(@[newSpan(5, 10, 0xFF0000), newSpan(8, 4, 0x00FF00), newSpan(-3, 2, 0x0000FF), newSpan(1000, 5, 0xFF00FF)])
discard shot("")
check "malformed spans are survived", true
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
