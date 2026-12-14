## Compile-time embedding of the explorer's text resources (views, css, locales, Haxe sources), so the same
## program runs unchanged natively and in the browser. Text is emitted as cstring literals on the js target.
import std/[macros, os, strutils]

macro embedText*(root: static string, exts: static seq[string], prefix: static string = ""): untyped =
  ## (key, content) for every file below `root` (relative to this file's dir) with one of `exts`;
  ## key = prefix & path relative to root.
  var items = newNimNode(nnkBracket)
  let base = parentDir(currentSourcePath()) / root
  var cond = ""
  for e in exts:
    if cond.len > 0: cond.add " -o "
    cond.add "-name '*." & e & "'"
  let listing = staticExec("find \"" & base & "\" -type f \\( " & cond & " \\) | sort")
  for path in listing.splitLines():
    if path.len == 0: continue
    let key = prefix & path[base.len + 1 .. ^1]
    var content = newCall(bindSym"staticRead", newLit(path))
    when defined(js): content = newCall(ident"cstring", content)
    items.add(newTree(nnkTupleConstr, newLit(key), content))
  result = newTree(nnkPrefix, ident"@", items)

# ------------------------------------------------------------------------------------------------------------------
# Nim code tabs: the explorer shows the real Nim source of each view / component (not the original Haxe).
# The slices are cut out of views/*.nim and custom.nim at compile time, so they can never drift from the code that runs.

proc isCodeLine(line: string): bool =
  ## a line at column 0 that is not a comment (declaration / statement)
  line.len > 0 and line[0] notin {' ', '\t', '#'}

proc column0Break(line: string): bool =
  line.len > 0 and line[0] notin {' ', '\t'}

proc sliceFrom(lines: seq[string], start: int, stopAtType: bool): string =
  ## lines[start ..] (plus the comments right above it) up to the next column 0 declaration/comment.
  ## Column 0 text inside triple quoted strings (xml templates) does not end the slice.
  var first = start
  while first > 0 and lines[first - 1].startsWith("#") and not lines[first - 1].startsWith("# ---"): dec first
  var stop = lines.len
  var inQuote = false
  var k = start
  while k < lines.len:
    let l = lines[k]
    if k > start and not inQuote and column0Break(l):
      if not stopAtType or l.startsWith("type ") or l.startsWith("# ---") or l.startsWith("proc register"):
        stop = k
        break
    if l.count("\"\"\"") mod 2 == 1: inQuote = not inQuote
    inc k
  while stop > first and lines[stop - 1].strip().len == 0: dec stop
  for i in first ..< stop:
    result.add lines[i]
    result.add "\n"

proc findDecl(lines: seq[string], kinds: seq[string], name: string): int =
  for i, l in lines:
    for kd in kinds:
      if l.startsWith(kd & " " & name & "(") or l.startsWith(kd & " " & name & "*(") or l.startsWith(kd & " " & name & " ") or
          l.startsWith(kd & " " & name & "*"):
        return i
  -1

macro embedNimSlices*(): untyped =
  ## (key, source) pairs: "src/views/<View>.nim" for every registerView("<View>", setup) found in views/*.nim,
  ## "src/custom/<Name>.nim" for the custom components in custom.nim and "src/windows/<Name>.nim" for the example windows.
  var items = newNimNode(nnkBracket)
  let base = parentDir(currentSourcePath())
  proc addItem(items: NimNode, key, content: string) =
    var c: NimNode = newLit(content)
    when defined(js): c = newCall(ident"cstring", c)
    items.add(newTree(nnkTupleConstr, newLit(key), c))
  # views
  var windowsFile: seq[string] = @[]
  var dataViewsFile: seq[string] = @[]
  for path in staticExec("ls \"" & base & "/views/\"*.nim").splitLines():
    if path.len == 0: continue
    let lines = staticRead(path).splitLines()
    if path.endsWith("window_views.nim"): windowsFile = lines
    if path.endsWith("/data_views.nim"): dataViewsFile = lines
    for l in lines:
      let t = l.strip()
      if t.startsWith("registerView(\""):
        let q2 = t.find('"', 14)
        let viewName = t[14 ..< q2]
        var rest = t[q2 + 1 .. ^1].strip(chars = {',', ' '})
        var ident = ""
        for ch in rest:
          if ch in IdentChars: ident.add ch else: break
        let at = findDecl(lines, @["proc"], ident)
        if at >= 0: addItem(items, "src/views/" & viewName & ".nim", sliceFrom(lines, at, false))
  let dd = findDecl(dataViewsFile, @["type"], "MyDropDownHandler")
  if dd >= 0: addItem(items, "src/views/MyDropDownHandlerView.nim", sliceFrom(dataViewsFile, dd, true))
  # custom components
  let custom = staticRead(base / "custom.nim").splitLines()
  for name in ["Noise", "MiniGraph", "ColorTable", "DemoGraph"]:
    let at = findDecl(custom, @["type"], name)
    if at >= 0: addItem(items, "src/custom/" & name & ".nim", sliceFrom(custom, at, true))
  for (name, ctor) in [("MyListViewItemRenderer", "newMyListViewItemRenderer"), ("IFrame", "newIFrame"),
                       ("PropertyGroupVector", "newPropertyGroupVector"), ("PropertyGroupArray", "newPropertyGroupArray")]:
    let at = findDecl(custom, @["proc"], ctor)
    if at >= 0: addItem(items, "src/custom/" & name & ".nim", sliceFrom(custom, at, false))
  for name in ["SimpleFormWindow", "SimpleGraphWindow", "InlineDialogsWindow"]:
    let at = findDecl(windowsFile, @["proc"], "new" & name)
    if at >= 0: addItem(items, "src/windows/" & name & ".nim", sliceFrom(windowsFile, at, false))
  result = newTree(nnkPrefix, ident"@", items)
