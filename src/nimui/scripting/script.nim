## A small hscript-compatible script engine (the subset used by HaxeUI XML: inline `onclick="..."`
## handlers, `<script>` blocks and `${...}` bindings). Values are `Variant`; the world (components,
## static classes) is reached through the hooks of a `ScriptContext`, so this module has no UI dependency.
##
## Supported: literals (numbers, 'str' / "str", true/false/null), identifiers, `this`, member access,
## calls, indexing, arrays, unary ! - +, binary + - * / % == != < > <= >= && ||, ternary, assignment
## (= += -= *= /=, chainable), var, if/else, for (x in expr), while, function declarations, return.
import std/[tables, strutils, options, math]
import ../util/variant

type
  TokKind = enum tkNum, tkStr, tkIdent, tkOp, tkEof
  Token = object
    kind: TokKind
    text: string
    num: float
    isInt: bool

  NodeKind* = enum
    nkNum, nkStr, nkBool, nkNull, nkIdent, nkMember, nkCall, nkIndex, nkUnary, nkBinary, nkAssign,
    nkTernary, nkArray, nkBlock, nkVar, nkIf, nkFor, nkWhile, nkFunc, nkReturn, nkExprStmt

  Node* = ref object
    kind*: NodeKind
    s*: string                 ## identifier / operator / string value
    n*: float
    isInt*: bool
    b*: bool
    kids*: seq[Node]           ## operands / statements; see the parser for each kind's layout
    params*: seq[string]

  ScriptError* = object of CatchableError
  ScriptReturn = object of CatchableError
    value: Variant

  ScriptContext* = ref object
    functions*: Table[string, Node]          ## functions declared by <script> blocks
    globals*: Table[string, Variant]         ## variables declared at script top level
    lookupName*: proc(name: string, found: var bool): Variant {.closure.}               ## component ids, `this`, ...
    getMember*: proc(base: Variant, name: string, found: var bool): Variant {.closure.}
    setMember*: proc(base: Variant, name: string, value: Variant): bool {.closure.}
    callMethod*: proc(base: Variant, name: string, args: seq[Variant], found: var bool): Variant {.closure.}
    getGlobal*: proc(path: string, found: var bool): Variant {.closure.}                ## static classes: a.b.C.prop
    setGlobal*: proc(path: string, value: Variant): bool {.closure.}
    callGlobal*: proc(path: string, args: seq[Variant], found: var bool): Variant {.closure.}

  Env* = ref object
    vars: Table[string, Variant]
    parent: Env
    isTop: bool                ## top-level of a run(): `var` declares a context global
    ctx*: ScriptContext

proc scriptError(msg: string) = raise newException(ScriptError, msg)

# ------------------------------------------------------------------ lexer
proc tokenize(src: string): seq[Token] =
  var i = 0
  let n = src.len
  while i < n:
    let c = src[i]
    if c in {' ', '\t', '\r', '\n'}: inc i
    elif c == '/' and i + 1 < n and src[i + 1] == '/':
      while i < n and src[i] != '\n': inc i
    elif c == '/' and i + 1 < n and src[i + 1] == '*':
      i += 2
      while i + 1 < n and not (src[i] == '*' and src[i + 1] == '/'): inc i
      i += 2
    elif c in {'0'..'9'} or (c == '.' and i + 1 < n and src[i + 1] in {'0'..'9'}):
      var j = i
      var isInt = true
      if c == '0' and i + 1 < n and src[i + 1] in {'x', 'X'}:
        j = i + 2
        while j < n and src[j] in HexDigits: inc j
        result.add Token(kind: tkNum, num: float(parseHexInt(src[i ..< j])), isInt: true)
        i = j
        continue
      while j < n and (src[j] in {'0'..'9'} or (src[j] == '.' and j + 1 < n and src[j + 1] in {'0'..'9'})):
        if src[j] == '.': isInt = false
        inc j
      result.add Token(kind: tkNum, num: parseFloat(src[i ..< j]), isInt: isInt)
      i = j
    elif c in IdentStartChars:
      var j = i
      while j < n and (src[j] in IdentChars): inc j
      result.add Token(kind: tkIdent, text: src[i ..< j])
      i = j
    elif c == '\'' or c == '"':
      var j = i + 1
      var sb = ""
      while j < n and src[j] != c:
        if src[j] == '\\' and j + 1 < n:
          inc j
          case src[j]
          of 'n': sb.add '\n'
          of 't': sb.add '\t'
          of 'r': sb.add '\r'
          else: sb.add src[j]
        else: sb.add src[j]
        inc j
      result.add Token(kind: tkStr, text: sb)
      i = j + 1
    else:
      var op = $c
      if i + 1 < n:
        let two = src[i .. i + 1]
        if two in ["==", "!=", "<=", ">=", "&&", "||", "+=", "-=", "*=", "/=", "=>", "++", "--"]: op = two
      result.add Token(kind: tkOp, text: op)
      i += op.len
  result.add Token(kind: tkEof)

# ------------------------------------------------------------------ parser
type Parser = object
  toks: seq[Token]
  pos: int

proc peek(p: Parser): Token = p.toks[p.pos]
proc advance(p: var Parser): Token =
  result = p.toks[p.pos]
  if p.pos < p.toks.high: inc p.pos
proc isOp(p: Parser, s: string): bool = p.peek.kind == tkOp and p.peek.text == s
proc isKw(p: Parser, s: string): bool = p.peek.kind == tkIdent and p.peek.text == s
proc accept(p: var Parser, s: string): bool =
  if (p.peek.kind == tkOp or p.peek.kind == tkIdent) and p.peek.text == s:
    discard p.advance(); return true
proc expect(p: var Parser, s: string) =
  if not p.accept(s): scriptError("expected '" & s & "' but found '" & p.peek.text & "'")

proc mk(kind: NodeKind, s = "", kids: seq[Node] = @[]): Node = Node(kind: kind, s: s, kids: kids)

proc parseExpr(p: var Parser): Node
proc parseStatement(p: var Parser): Node

proc binPrec(op: string): int =
  case op
  of "||": 1
  of "&&": 2
  of "==", "!=": 3
  of "<", ">", "<=", ">=": 4
  of "+", "-": 5
  of "*", "/", "%": 6
  else: 0

proc parsePrimary(p: var Parser): Node =
  let t = p.advance()
  case t.kind
  of tkNum: result = Node(kind: nkNum, n: t.num, isInt: t.isInt)
  of tkStr: result = mk(nkStr, t.text)
  of tkIdent:
    case t.text
    of "true": result = Node(kind: nkBool, b: true)
    of "false": result = Node(kind: nkBool, b: false)
    of "null": result = mk(nkNull)
    else: result = mk(nkIdent, t.text)
  of tkOp:
    if t.text == "(":
      result = parseExpr(p)
      p.expect(")")
    elif t.text == "[":
      result = mk(nkArray)
      while not p.isOp("]"):
        result.kids.add parseExpr(p)
        if not p.accept(","): break
      p.expect("]")
    else: scriptError("unexpected '" & t.text & "'")
  else: scriptError("unexpected end of script")

proc parsePostfix(p: var Parser): Node =
  result = parsePrimary(p)
  while true:
    if p.accept("."):
      let name = p.advance()
      result = mk(nkMember, name.text, @[result])
    elif p.isOp("("):
      discard p.advance()
      var call = mk(nkCall, "", @[result])
      while not p.isOp(")"):
        call.kids.add parseExpr(p)
        if not p.accept(","): break
      p.expect(")")
      result = call
    elif p.isOp("["):
      discard p.advance()
      let idx = parseExpr(p)
      p.expect("]")
      result = mk(nkIndex, "", @[result, idx])
    else: break

proc parseUnary(p: var Parser): Node =
  if p.isOp("!") or p.isOp("-") or p.isOp("+"):
    let op = p.advance().text
    return mk(nkUnary, op, @[parseUnary(p)])
  parsePostfix(p)

proc parseBinary(p: var Parser, minPrec: int): Node =
  result = parseUnary(p)
  while p.peek.kind == tkOp and binPrec(p.peek.text) >= minPrec and binPrec(p.peek.text) > 0:
    let op = p.advance().text
    let rhs = parseBinary(p, binPrec(op) + 1)
    result = mk(nkBinary, op, @[result, rhs])

proc parseTernary(p: var Parser): Node =
  result = parseBinary(p, 1)
  if p.accept("?"):
    let a = parseExpr(p)
    p.expect(":")
    let b = parseExpr(p)
    result = mk(nkTernary, "", @[result, a, b])

proc parseExpr(p: var Parser): Node =
  result = parseTernary(p)
  if p.peek.kind == tkOp and p.peek.text in ["=", "+=", "-=", "*=", "/="]:
    if result.kind notin {nkIdent, nkMember, nkIndex}: scriptError("invalid assignment target")
    let op = p.advance().text
    result = mk(nkAssign, op, @[result, parseExpr(p)])

proc parseBlock(p: var Parser): Node =
  p.expect("{")
  result = mk(nkBlock)
  while not p.isOp("}") and p.peek.kind != tkEof:
    result.kids.add parseStatement(p)
  p.expect("}")

proc parseStatement(p: var Parser): Node =
  if p.isOp("{"): return parseBlock(p)
  if p.accept(";"): return mk(nkBlock)
  if p.accept("var"):
    let name = p.advance().text
    result = mk(nkVar, name)
    if p.accept("="): result.kids.add parseExpr(p)
    discard p.accept(";")
  elif p.accept("function"):
    let name = p.advance().text
    result = mk(nkFunc, name)
    p.expect("(")
    while not p.isOp(")"):
      result.params.add p.advance().text
      if not p.accept(","): break
    p.expect(")")
    result.kids.add parseBlock(p)
  elif p.accept("if"):
    p.expect("(")
    let cond = parseExpr(p)
    p.expect(")")
    result = mk(nkIf, "", @[cond, parseStatement(p)])
    if p.accept("else"): result.kids.add parseStatement(p)
  elif p.accept("for"):
    p.expect("(")
    let name = p.advance().text
    p.expect("in")
    let iter = parseExpr(p)
    p.expect(")")
    result = mk(nkFor, name, @[iter, parseStatement(p)])
  elif p.accept("while"):
    p.expect("(")
    let cond = parseExpr(p)
    p.expect(")")
    result = mk(nkWhile, "", @[cond, parseStatement(p)])
  elif p.accept("return"):
    result = mk(nkReturn)
    if not p.isOp(";") and not p.isOp("}") and p.peek.kind != tkEof: result.kids.add parseExpr(p)
    discard p.accept(";")
  else:
    result = mk(nkExprStmt, "", @[parseExpr(p)])
    discard p.accept(";")

proc parseScript*(src: string): Node =
  ## a whole script (statements) as a block node
  var p = Parser(toks: tokenize(src))
  result = mk(nkBlock)
  while p.peek.kind != tkEof:
    result.kids.add parseStatement(p)

proc parseExpression*(src: string): Node =
  var p = Parser(toks: tokenize(src))
  result = parseExpr(p)

# ------------------------------------------------------------------ interpreter
proc newEnv*(ctx: ScriptContext, parent: Env = nil): Env = Env(ctx: ctx, parent: parent, vars: initTable[string, Variant]())

proc define*(env: Env, name: string, value: Variant) = env.vars[name] = value

proc findVar(env: Env, name: string): Env =
  var e = env
  while not e.isNil:
    if e.vars.hasKey(name): return e
    e = e.parent

const pathKey = "__path"
proc pathMarker(path: string): Variant =
  Variant(kindVal: vkObject, objVal: {pathKey: toVariant(path)}.toTable)
proc isPath(v: Variant): bool = v.kind == vkObject and v.objVal.hasKey(pathKey)
proc pathOf(v: Variant): string = v.objVal[pathKey].toString()

proc isNumeric(v: Variant): bool = v.kind in {vkInt, vkFloat}

proc truthy*(v: Variant): bool =
  case v.kind
  of vkNull: false
  of vkBool: v.boolVal
  of vkInt: v.intVal != 0
  of vkFloat: v.floatVal != 0.0
  of vkString: v.strVal.len > 0
  else: true

proc looseEquals(a, b: Variant): bool =
  if a.kind == vkNull or b.kind == vkNull: return a.kind == b.kind
  if isNumeric(a) and isNumeric(b): return a.toFloat() == b.toFloat()
  if a.kind == vkString and b.kind == vkString: return a.strVal == b.strVal
  if a.kind == vkBool and b.kind == vkBool: return a.boolVal == b.boolVal
  if a.kind == vkComponent and b.kind == vkComponent: return a.compRef == b.compRef
  if a.kind == vkString or b.kind == vkString: return a.toString() == b.toString()
  false

proc binary(op: string, a, b: Variant): Variant =
  case op
  of "+":
    if a.kind == vkString or b.kind == vkString: return toVariant(a.toString() & b.toString())
    if a.kind == vkInt and b.kind == vkInt: return toVariant(a.intVal + b.intVal)
    return toVariant(a.toFloat() + b.toFloat())
  of "-":
    if a.kind == vkInt and b.kind == vkInt: return toVariant(a.intVal - b.intVal)
    return toVariant(a.toFloat() - b.toFloat())
  of "*":
    if a.kind == vkInt and b.kind == vkInt: return toVariant(a.intVal * b.intVal)
    return toVariant(a.toFloat() * b.toFloat())
  of "/": return toVariant(a.toFloat() / b.toFloat())
  of "%":
    if a.kind == vkInt and b.kind == vkInt and b.intVal != 0: return toVariant(a.intVal mod b.intVal)
    return toVariant(math.floorMod(a.toFloat(), b.toFloat()))
  of "==": return toVariant(looseEquals(a, b))
  of "!=": return toVariant(not looseEquals(a, b))
  of "<": return toVariant(a.toFloat() < b.toFloat())
  of ">": return toVariant(a.toFloat() > b.toFloat())
  of "<=": return toVariant(a.toFloat() <= b.toFloat())
  of ">=": return toVariant(a.toFloat() >= b.toFloat())
  else: scriptError("unknown operator " & op)

proc eval*(n: Node, env: Env): Variant

proc callFunction(env: Env, fn: Node, args: seq[Variant]): Variant =
  let local = newEnv(env.ctx, nil)
  for i, name in fn.params:
    local.define(name, if i < args.len: args[i] else: newVariant())
  try:
    discard eval(fn.kids[0], local)
  except ScriptReturn as r:
    return r.value
  newVariant()

proc getMemberOf(env: Env, base: Variant, name: string): Variant =
  if isPath(base):
    let path = pathOf(base) & "." & name
    var found = false
    if not env.ctx.getGlobal.isNil:
      let v = env.ctx.getGlobal(path, found)
      if found: return v
    return pathMarker(path)
  var found = false
  if not env.ctx.getMember.isNil:
    let v = env.ctx.getMember(base, name, found)
    if found: return v
  if base.kind == vkObject and base.objVal.hasKey(name): return base.objVal[name]
  if base.kind == vkArray and name == "length": return toVariant(base.arrVal.len)
  if base.kind == vkString and name == "length": return toVariant(base.strVal.len)
  newVariant()

proc assignTo(target: Node, value: Variant, env: Env) =
  case target.kind
  of nkIdent:
    let e = findVar(env, target.s)
    if not e.isNil: e.vars[target.s] = value
    else: env.ctx.globals[target.s] = value
  of nkMember:
    let base = eval(target.kids[0], env)
    if isPath(base):
      if env.ctx.setGlobal.isNil or not env.ctx.setGlobal(pathOf(base) & "." & target.s, value):
        scriptError("cannot assign " & pathOf(base) & "." & target.s)
    elif env.ctx.setMember.isNil or not env.ctx.setMember(base, target.s, value):
      scriptError("cannot set property '" & target.s & "'")
  of nkIndex: scriptError("index assignment is not supported (arrays are values)")
  else: scriptError("invalid assignment")

proc eval*(n: Node, env: Env): Variant =
  case n.kind
  of nkNum: return (if n.isInt: toVariant(int(n.n)) else: toVariant(n.n))
  of nkStr: return toVariant(n.s)
  of nkBool: return toVariant(n.b)
  of nkNull: return newVariant()
  of nkIdent:
    let e = findVar(env, n.s)
    if not e.isNil: return e.vars[n.s]
    if env.ctx.globals.hasKey(n.s): return env.ctx.globals[n.s]
    var found = false
    if not env.ctx.lookupName.isNil:
      let v = env.ctx.lookupName(n.s, found)
      if found: return v
    return pathMarker(n.s)
  of nkMember: return getMemberOf(env, eval(n.kids[0], env), n.s)
  of nkIndex:
    let base = eval(n.kids[0], env)
    let idx = eval(n.kids[1], env)
    if base.kind == vkArray and idx.isNumeric:
      let i = idx.toInt()
      return (if i in 0 ..< base.arrVal.len: base.arrVal[i] else: newVariant())
    if base.kind == vkString and idx.isNumeric:
      let i = idx.toInt()
      return (if i in 0 ..< base.strVal.len: toVariant($base.strVal[i]) else: newVariant())
    return getMemberOf(env, base, idx.toString())
  of nkArray:
    var items: seq[Variant]
    for k in n.kids: items.add eval(k, env)
    return toVariantSeq(items)
  of nkUnary:
    let v = eval(n.kids[0], env)
    case n.s
    of "!": return toVariant(not truthy(v))
    of "-": return (if v.kind == vkInt: toVariant(-v.intVal) else: toVariant(-v.toFloat()))
    else: return v
  of nkBinary:
    if n.s == "&&":
      let a = eval(n.kids[0], env)
      return (if truthy(a): eval(n.kids[1], env) else: a)
    if n.s == "||":
      let a = eval(n.kids[0], env)
      return (if truthy(a): a else: eval(n.kids[1], env))
    return binary(n.s, eval(n.kids[0], env), eval(n.kids[1], env))
  of nkTernary:
    return (if truthy(eval(n.kids[0], env)): eval(n.kids[1], env) else: eval(n.kids[2], env))
  of nkAssign:
    var v = eval(n.kids[1], env)
    if n.s != "=":
      v = binary(n.s[0 ..< 1], eval(n.kids[0], env), v)
    assignTo(n.kids[0], v, env)
    return v
  of nkCall:
    var args: seq[Variant]
    for i in 1 ..< n.kids.len: args.add eval(n.kids[i], env)
    let callee = n.kids[0]
    if callee.kind == nkIdent:
      if env.ctx.functions.hasKey(callee.s): return callFunction(env, env.ctx.functions[callee.s], args)
      var found = false
      if not env.ctx.callGlobal.isNil:
        let v = env.ctx.callGlobal(callee.s, args, found)
        if found: return v
      scriptError("unknown function " & callee.s)
    if callee.kind == nkMember:
      let base = eval(callee.kids[0], env)
      if isPath(base):
        var found = false
        if not env.ctx.callGlobal.isNil:
          let v = env.ctx.callGlobal(pathOf(base) & "." & callee.s, args, found)
          if found: return v
        scriptError("unknown function " & pathOf(base) & "." & callee.s)
      var found = false
      if not env.ctx.callMethod.isNil:
        let v = env.ctx.callMethod(base, callee.s, args, found)
        if found: return v
      scriptError("unknown method '" & callee.s & "'")
    scriptError("not callable")
  of nkBlock:
    for k in n.kids: discard eval(k, env)
    return newVariant()
  of nkExprStmt: return eval(n.kids[0], env)
  of nkVar:
    let v = (if n.kids.len > 0: eval(n.kids[0], env) else: newVariant())
    if env.isTop: env.ctx.globals[n.s] = v else: env.define(n.s, v)
    return newVariant()
  of nkIf:
    if truthy(eval(n.kids[0], env)): discard eval(n.kids[1], env)
    elif n.kids.len > 2: discard eval(n.kids[2], env)
    return newVariant()
  of nkFor:
    let it = eval(n.kids[0], env)
    let items = (if it.kind == vkArray: it.arrVal else: @[])
    let local = newEnv(env.ctx, env)
    for item in items:
      local.define(n.s, item)
      discard eval(n.kids[1], local)
    return newVariant()
  of nkWhile:
    var guard = 0
    while truthy(eval(n.kids[0], env)) and guard < 100000:
      discard eval(n.kids[1], env)
      inc guard
    return newVariant()
  of nkFunc:
    env.ctx.functions[n.s] = n
    return newVariant()
  of nkReturn:
    var r = new(ScriptReturn)
    r.msg = "return"
    r.value = (if n.kids.len > 0: eval(n.kids[0], env) else: newVariant())
    raise r

proc run*(ctx: ScriptContext, src: string, env: Env = nil): Variant =
  ## parse and execute statements; returns the value of the last expression statement
  let prog = parseScript(src)
  var e = env
  if e.isNil:
    e = newEnv(ctx)
    e.isTop = true
  for k in prog.kids:
    result = eval(k, e)
  # function declarations at top level are registered by `eval`; nothing else to do

proc callNamed*(ctx: ScriptContext, name: string, args: seq[Variant], env: Env = nil): Variant =
  if not ctx.functions.hasKey(name): scriptError("unknown function " & name)
  callFunction((if env.isNil: newEnv(ctx) else: env), ctx.functions[name], args)

proc newScriptContext*(): ScriptContext =
  ScriptContext(functions: initTable[string, Node](), globals: initTable[string, Variant]())
