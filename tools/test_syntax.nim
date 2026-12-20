import std/strutils
import ../src/nimui/util/syntax_highlight
import ../src/nimui/util/text_span
var failures = 0
proc check(name: string, ok: bool, info = "") =
  echo (if ok: "PASS  " else: "FAIL  "), name, (if info.len > 0: "  (" & info & ")" else: "")
  if not ok: inc failures
proc colorAt(spans: seq[TextSpan], pos: int): int =
  for s in spans:
    if pos >= s.start and pos < s.start + s.len: return s.color
  -1
let t = lightTheme
let nimSrc = "proc foo*(x: int): string =  # note\n  let s = \"a\\\"b\" & $42\n  result = s"
let sp = highlight(nimSrc, "nim")
check "nim: keyword proc", colorAt(sp, 0) == t.keyword and colorAt(sp, 3) == t.keyword
check "nim: identifier foo is plain", colorAt(sp, 5) == -1
check "nim: type int is plain (lowercase)", colorAt(sp, nimSrc.find("int")) == -1
check "nim: comment to end of line", colorAt(sp, nimSrc.find("# note")) == t.comment and colorAt(sp, nimSrc.find("note") + 3) == t.comment and colorAt(sp, nimSrc.find("\n")) == -1
check "nim: string with escaped quote is one span", colorAt(sp, nimSrc.find("\"a")) == t.str and colorAt(sp, nimSrc.find("b\"")) == t.str and colorAt(sp, nimSrc.find("& $")) == -1
check "nim: number", colorAt(sp, nimSrc.find("42")) == t.number
check "nim: keyword let / result is plain", colorAt(sp, nimSrc.find("let")) == t.keyword and colorAt(sp, nimSrc.find("result")) == -1
check "nim: capitalised identifier is a type", colorAt(highlight("var x: Table[string, int]", "nim"), 7) == t.typeName
check "nim: block comment", colorAt(highlight("a #[ x\ny ]# b", "nim"), 6) == t.comment and colorAt(highlight("a #[ x\ny ]# b", "nim"), 12) == -1
let xml = "<?xml version=\"1.0\"?>\n<vbox id='a'><!-- c --><label text=\"hi\"/></vbox>"
let sx = highlight(xml, "xml")
check "xml: tag names and brackets", colorAt(sx, xml.find("<vbox")) == t.tag and colorAt(sx, xml.find("vbox")) == t.tag and colorAt(sx, xml.find("'a'>") + 3) == t.tag
check "xml: attribute name and value", colorAt(sx, xml.find("id")) == t.attribute and colorAt(sx, xml.find("'a'")) == t.str
check "xml: comment", colorAt(sx, xml.find("<!--")) == t.comment and colorAt(sx, xml.find("c -->")) == t.comment
check "xml: text between tags is plain", colorAt(highlight("<a>hello</a>", "xml"), 5) == -1
let css = ".a { color: #fff; width: 10px; /* x */ }"
let sc = highlight(css, "css")
check "css: selector", colorAt(sc, 1) == t.tag
check "css: property name", colorAt(sc, css.find("color")) == t.property
check "css: color value", colorAt(sc, css.find("#fff")) == t.number and colorAt(sc, css.find("10px")) == t.number
check "css: comment", colorAt(sc, css.find("/* x")) == t.comment
let js = "{\"k\": [1, true, \"v\"]}"
let sj = highlight(js, "json")
check "json: key vs value string", colorAt(sj, 2) == t.property and colorAt(sj, js.find("\"v\"") + 1) == t.str
check "json: number and literal", colorAt(sj, js.find("1,")) == t.number and colorAt(sj, js.find("true")) == t.keyword
# positions are runes, not bytes
let u = "# é\nproc x"
let su = highlight(u, "nim")
check "utf-8: spans count characters", colorAt(su, 4) == t.keyword and colorAt(su, 2) == t.comment, $su.len
check "unknown language gives no spans", highlight("anything", "brainfuck").len == 0
check "empty text", highlight("", "nim").len == 0
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
