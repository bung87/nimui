## Compile-time reflection utilities converting AST parameters, resolving file paths,
## scanning asset directories with inclusions/exclusions, and generating config code.

import std/macros
import std/[strutils, tables, os, re]
import ../util/generic_config

type
  ClassPathEntry* = object
    base*: string
    path*: string
    priority*: int

# AST Expression Converters
proc exprToTable*(params: NimNode): Table[string, string] =
  result = initTable[string, string]()
  if params.isNil or params.kind == nnkNilLit:
    return

  case params.kind
  of nnkTableConstr:
    for pair in params:
      if pair.kind == nnkExprColonExpr:
        result[repr(pair[0]).strip(chars = {'"'})] = repr(pair[1]).strip(chars = {'"'})
  of nnkStmtList:
    for node in params:
      if node.kind == nnkCall and node.len == 2:
        result[repr(node[0])] = repr(node[1]).strip(chars = {'"'})
  else: discard

proc exprToSeq*(params: NimNode): seq[string] =
  result = @[]
  if params.isNil or params.kind == nnkNilLit:
    return

  case params.kind
  of nnkBracket:
    for item in params:
      result.add(repr(item).strip(chars = {'"'}))
  of nnkStrLit:
    result.add(params.strVal)
  else: discard

# Compile-time File Resolution
proc resolveFile*(filePath: string, searchPaths: openArray[string] = ["src", "assets"]): string =
  if fileExists(filePath):
    return filePath

  for base in searchPaths:
    let combined = base / filePath
    if fileExists(combined):
      return combined
  ""

proc getExtension*(path: string): string =
  let dot = path.rfind('.')
  if dot != -1: path[dot + 1 .. ^1] else: ""

# Directory Scanner with Inclusions and Exclusions
proc scanClassPath*(baseDir: string,
                   processFileFn: proc(fullPath, base: string): bool {.closure.},
                   extensions: openArray[string] = ["xml", "json", "css", "png", "jpg"],
                   exclusions: openArray[string] = @[],
                   inclusions: openArray[string] = @[]): seq[ClassPathEntry] =
  result = @[]
  if not dirExists(baseDir): return

  for kind, path in walkDir(baseDir):
    let normalized = path.replace("\\", "/")
    if kind == pcDir:
      var skip = false
      for exc in exclusions:
        if exc in normalized:
          skip = true
          break
      if not skip:
        let sub = scanClassPath(normalized, processFileFn, extensions, exclusions, inclusions)
        result.add(sub)
    elif kind == pcFile:
      let ext = getExtension(normalized)
      if extensions.len == 0 or ext in extensions:
        var allowed = (inclusions.len == 0)
        for inc in inclusions:
          if inc in normalized:
            allowed = true
            break
        for exc in exclusions:
          if exc in normalized:
            allowed = false
            break

        if allowed:
          let entry = ClassPathEntry(base: baseDir, path: normalized, priority: 0)
          result.add(entry)
          if not processFileFn.isNil:
            discard processFileFn(normalized, baseDir)

# GenericConfig Code Synthesis
proc buildGenericConfigAst*(conf: GenericConfig, targetVar: NimNode, depth: int = 0): NimNode =
  result = newStmtList()
  if conf.isNil: return

  for k, v in conf.values:
    let keyLit = newStrLitNode(k)
    let valLit = newStrLitNode(v)
    result.add newCall(
      newDotExpr(newDotExpr(targetVar, ident("values")), ident("[]=")),
      keyLit,
      valLit
    )

  for secName, subConfigs in conf.sections:
    let secLit = newStrLitNode(secName)
    for sub in subConfigs:
      let secVar = genSym(nskLet, "section")
      result.add newLetStmt(secVar, newCall(newDotExpr(targetVar, ident("addSection")), secLit))
      let subStmts = buildGenericConfigAst(sub, secVar, depth + 1)
      result.add(subStmts)
