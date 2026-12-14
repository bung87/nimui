## the explorer's code tabs show real Nim code cut out of the sources (no Haxe), and every listed .hx maps to one or is dropped
import std/[strutils, os]
import ../examples/explorer/data
import ../examples/explorer/view_table
var failures = 0
proc check(name: string, ok: bool) =
  if ok: echo "PASS  ", name
  else:
    echo "FAIL  ", name
    inc failures
var shown = 0
var dropped: seq[string] = @[]
for info in viewList:
  for f in info.relevantFiles:
    if f.endsWith(".hx"):
      let key = f[0 ..< f.len - 3] & ".nim"
      if hasResourceText(key):
        inc shown
        let t = resourceText(key)
        if t.len < 30 or ("proc " notin t and "type " notin t):
          check("slice looks like code: " & key, false)
        if "import haxe" in t or "@:bind" in t or "function " in t:
          check("no Haxe in " & key, false)
      else:
        dropped.add f
echo "dropped: ", dropped.join(" ")
echo "nim tabs: ", shown, ", views/components without nim code: ", dropped.len
check "most code tabs resolved", shown >= 28
check "ListViewsView slice", "listViews" in resourceText("src/views/ListViewsView.nim")
check "Noise component slice", "Noise" in resourceText("src/custom/Noise.nim")
check "xml tabs are the real files", resourceText("views/buttons.xml").len > 100
echo "failures: ", failures
