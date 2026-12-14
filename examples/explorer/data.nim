## The explorer's embedded text resources.
import std/tables
import ./embed

when defined(js):
  const assetList = embedText("assets", @["xml", "css", "properties", "sample"])
  const sourceList = embedNimSlices()
else:
  const assetList = embedText("assets", @["xml", "css", "properties", "sample"])
  const sourceList = embedNimSlices()

var gText: Table[string, string]
var gInit = false
proc initText() =
  if gInit: return
  gInit = true
  for (k, v) in assetList: gText[k] = $v
  for (k, v) in sourceList: gText[k] = $v        # keys look like "src/views/ListViewsView.nim"

proc resourceText*(path: string): string =
  ## content of an embedded resource ("views/buttons.xml", "src/views/ListViewsView.nim", ...); "" when unknown
  initText()
  gText.getOrDefault(path)

proc hasResourceText*(path: string): bool =
  initText()
  gText.hasKey(path)
