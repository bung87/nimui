## Compile-time AST helper inspecting and modifying Nim type definitions, fields,
## properties, getters, setters, and pragmas.

import std/macros
import std/[strutils, tables]

type
  FieldBuilder* = ref object
    node*: NimNode
    name*: string
    typeName*: string
    isVar*: bool
    isMethod*: bool
    pragmas*: seq[string]

  FunctionBuilder* = ref object
    node*: NimNode
    name*: string
    returnType*: string
    args*: seq[tuple[name: string, typeName: string]]
    body*: NimNode

  ClassBuilder* = ref object
    typeDefNode*: NimNode
    name*: string
    superName*: string
    fields*: seq[FieldBuilder]
    methods*: seq[FunctionBuilder]
    pragmas*: seq[string]

# FieldBuilder Implementation
proc newFieldBuilder*(node: NimNode): FieldBuilder =
  result = FieldBuilder(node: node, pragmas: @[])
  case node.kind
  of nnkIdentDefs:
    result.isVar = true
    if node[0].kind == nnkIdent:
      result.name = $node[0]
    elif node[0].kind == nnkPostfix:
      result.name = $node[0][1]
    if node[1].kind == nnkIdent:
      result.typeName = $node[1]
  of nnkProcDef, nnkMethodDef:
    result.isMethod = true
    result.name = $node.name
  else: discard

proc hasPragma*(self: FieldBuilder, pragmaName: string): bool =
  pragmaName in self.pragmas

# FunctionBuilder Implementation
proc newFunctionBuilder*(node: NimNode): FunctionBuilder =
  result = FunctionBuilder(node: node, args: @[])
  result.name = $node.name
  let params = node.params
  if params[0].kind != nnkEmpty:
    result.returnType = repr(params[0])
  else:
    result.returnType = "void"

  for i in 1 ..< params.len:
    let defs = params[i]
    let tName = repr(defs[^2])
    for j in 0 ..< defs.len - 2:
      result.args.add((name: repr(defs[j]), typeName: tName))

  result.body = node.body

proc addStatement*(self: FunctionBuilder, stmt: NimNode) =
  if self.body.kind != nnkStmtList:
    self.body = newStmtList(self.body)
  self.body.add(stmt)

proc prependStatement*(self: FunctionBuilder, stmt: NimNode) =
  if self.body.kind != nnkStmtList:
    self.body = newStmtList(self.body)
  self.body.insert(0, stmt)

# ClassBuilder Implementation
proc parseTypeDef(self: ClassBuilder, node: NimNode) =
  if node.kind != nnkTypeDef: return
  self.typeDefNode = node

  # Type name and export check
  let nameNode = node[0]
  if nameNode.kind == nnkPostfix:
    self.name = $nameNode[1]
  elif nameNode.kind == nnkIdent:
    self.name = $nameNode

  # Extract SuperClass
  let typeDesc = node[2]
  if typeDesc.kind == nnkRefTy and typeDesc[0].kind == nnkObjectTy:
    let objTy = typeDesc[0]
    let inheritOpt = objTy[1]
    if inheritOpt.kind == nnkOfInherit:
      self.superName = repr(inheritOpt[0])

    # Extract object record fields
    let recList = objTy[2]
    if recList.kind == nnkRecList:
      for f in recList:
        if f.kind == nnkIdentDefs:
          self.fields.add(newFieldBuilder(f))

proc newClassBuilder*(typeDefNode: NimNode): ClassBuilder =
  result = ClassBuilder(
    typeDefNode: typeDefNode,
    name: "",
    superName: "",
    fields: @[],
    methods: @[],
    pragmas: @[]
  )
  result.parseTypeDef(typeDefNode)

proc hasField*(self: ClassBuilder, name: string): bool =
  for f in self.fields:
    if f.name == name: return true
  false

proc findField*(self: ClassBuilder, name: string): FieldBuilder =
  for f in self.fields:
    if f.name == name: return f
  nil

proc hasSuperClass*(self: ClassBuilder, requiredSuper: string): bool =
  self.superName == requiredSuper

proc addVar*(self: ClassBuilder, name, typeName: string, isExported: bool = true): NimNode =
  let identName = if isExported: postfix(ident(name), "*") else: ident(name)
  let def = newIdentDefs(identName, ident(typeName))
  if self.typeDefNode[2].kind == nnkRefTy and self.typeDefNode[2][0].kind == nnkObjectTy:
    var recList = self.typeDefNode[2][0][2]
    if recList.kind == nnkEmpty:
      recList = newNimNode(nnkRecList)
      self.typeDefNode[2][0][2] = recList
    recList.add(def)
    self.fields.add(newFieldBuilder(def))
  def

proc addGetter*(self: ClassBuilder, propName, typeName: string, body: NimNode): NimNode =
  let procName = ident(propName)
  result = newProc(
    name = postfix(procName, "*"),
    params = [ident(typeName), newIdentDefs(ident("self"), ident(self.name))],
    body = body
  )

proc addSetter*(self: ClassBuilder, propName, typeName: string, body: NimNode): NimNode =
  let procName = ident(propName & "=")
  result = newProc(
    name = postfix(procName, "*"),
    params = [ident("void"), newIdentDefs(ident("self"), ident(self.name)), newIdentDefs(ident("val"), ident(typeName))],
    body = body
  )

proc addMethod*(self: ClassBuilder, methodName, returnType: string, body: NimNode, isBase: bool = false): NimNode =
  let mName = postfix(ident(methodName), "*")
  result = newNimNode(nnkMethodDef)
  result.add(mName)
  result.add(newEmptyNode())
  result.add(newEmptyNode())

  var params = newNimNode(nnkFormalParams)
  params.add(if returnType.len > 0 and returnType != "void": ident(returnType) else: newEmptyNode())
  params.add(newIdentDefs(ident("self"), ident(self.name)))
  result.add(params)

  let pragmaNode = if isBase: newNimNode(nnkPragma).add(ident("base")) else: newEmptyNode()
  result.add(pragmaNode)
  result.add(newEmptyNode())
  result.add(body)

proc findMethod*(self: ClassBuilder, name: string): FunctionBuilder =
  for m in self.methods:
    if m.name == name: return m
  nil
