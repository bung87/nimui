## nim js -d:release -d:nimStringHash2 -o:/tmp/bhl.js tools/perf/bench_highlight.nim && node /tmp/bhl.js     (also: nim c -d:release -r ...)
import std/[times, strutils]
import ../../src/nimui/util/syntax_highlight
when defined(js):
  proc now(): float {.importjs: "performance.now()".}
else:
  proc now(): float = epochTime() * 1000.0
# ~30 KB of nim-ish and xml-ish text
var nimSrc, xmlSrc, cssSrc: string
for i in 0 ..< 400:
  nimSrc.add "proc foo" & $i & "*(x: int, s: string): Table[string, int] =  # comment " & $i & "\n  let y = \"str\\n\" & $x  # note\n  if x > 42: return nil else: result = default(Table[string, int])\n"
  xmlSrc.add "<property label=\"Label " & $i & "\" type=\"number\" value=\"" & $i & "\" />\n  <item text=\"a\"/><!-- c --><vbox id='x'><label text=\"y\"/></vbox>\n"
  cssSrc.add ".c" & $i & " > .x:hover { color: #fff; width: " & $i & "px; /* c */ margin: 0 auto; }\n"
proc bench(name, src, lang: string) =
  discard highlight(src, lang)       # warm up
  let t0 = now()
  var n = 0
  for _ in 0 ..< 10: n += highlight(src, lang).len
  echo name, ": ", src.len, " bytes, ", (now() - t0) / 10.0, " ms per highlight, ", n div 10, " spans"
bench("nim", nimSrc, "nim")
bench("xml", xmlSrc, "xml")
bench("css", cssSrc, "css")
