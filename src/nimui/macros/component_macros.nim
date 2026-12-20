## Compile-time macro engine parsing XML markup, wiring named component variables,
## cascading styles, synthesizing reactive bindings, and registering localization tags.

import std/macros
import std/[xmltree, xmlparser, strutils, options, tables]
import ../core/component
export component
import ../core/interactive_component
import ../styles/style
import ../events/ui_event
import ../locale/locale_manager
import ../parsers/ui/ui_ast
import ../parsers/ui/component_parser
import ../data/data_source_factory
import ./ast_helpers

# Style Cascading Macros
macro cascadeStylesTo*(targetId: static string, styleProperties: varargs[untyped]): untyped =
  ## Cascades style attributes from this component down to a named child component.
  result = newStmtList()
  let idLit = newStrLitNode(targetId)

  var checks = newStmtList()
  for prop in styleProperties:
    let pName = ident($prop)
    checks.add quote do:
      if not self.style.isNil and self.style.`pName`.isSome:
        if c.customStyle.`pName` != self.style.`pName`:
          c.customStyle.`pName` = self.style.`pName`
          invalidate = true

  result.add quote do:
    let c = findComponent[Component](self, `idLit`, recursive = true)
    if not c.isNil:
      var invalidate = false
      `checks`
      if invalidate:
        c.invalidateComponentStyle()

macro cascadeStylesToList*(targetType: typedesc, styleProperties: varargs[untyped]): untyped =
  ## Cascades style properties down to all matching child components of a specific type.
  result = newStmtList()
  var checks = newStmtList()
  for prop in styleProperties:
    let pName = ident($prop)
    checks.add quote do:
      if not self.style.isNil and self.style.`pName`.isSome:
        if c.customStyle.`pName` != self.style.`pName`:
          c.customStyle.`pName` = self.style.`pName`
          invalidate = true

  result.add quote do:
    let list = self.findComponents[`targetType`]("", maxDepth = 100)
    for c in list:
      var invalidate = false
      `checks`
      if invalidate:
        c.invalidateComponentStyle()

# Reactive Bindings Helpers
proc bindComponentProperty*(sourceComp: Component, sourceProp: string,
                           targetComp: Component, targetProp: string) =
  ## Establishes a reactive property-change binding between two components.
  proc updateVal() =
    let v = case sourceProp
    of "text": toVariant(sourceComp.text)
    of "value": sourceComp.value
    else: newVariant()

    case targetProp
    of "text": targetComp.text = v.toString()
    of "value": targetComp.value = v
    else: discard

  updateVal()
  sourceComp.registerEvent(EventChange, proc(e: UIEvent) =
    updateVal()
  )

# Full XML Component Builder Macro
macro buildComponentView*(xmlLiteral: static string): untyped =
  ## Compile-time macro parsing XML declarations, expanding components,
  ## and establishing reactive data and localization bindings.
  let xml = parseXml(xmlLiteral)
  var namedComponents: seq[tuple[id, typeName, varName: string]] = @[]
  var bindings: seq[tuple[targetVar, targetProp, sourceId, sourceProp: string]] = @[]
  var languageBindings: seq[tuple[targetVar, targetProp, stringId: string]] = @[]

  var idCounter = 0

  proc processXml(node: XmlNode, parentVar: string): NimNode =
    if node.kind != xnElement: return newNilLit()

    inc idCounter
    let curVar = "c_" & $idCounter
    let compType = node.tag.toLowerAscii().replace("-", "")

    let ctorIdent = case compType
    of "button": ident("newButton")
    of "label": ident("newLabel")
    of "image": ident("newImage")
    of "textfield": ident("newTextField")
    of "textarea": ident("newTextArea")
    of "checkbox": ident("newCheckBox")
    of "optionbox": ident("newOptionBox")
    of "switch": ident("newSwitch")
    of "slider": ident("newHorizontalSlider")
    of "scroll": ident("newHorizontalScroll")
    of "progress": ident("newHorizontalProgress")
    of "box": ident("newBox")
    of "hbox": ident("newHBox")
    of "vbox": ident("newVBox")
    of "grid": ident("newGrid")
    of "stack": ident("newStack")
    of "card": ident("newCard")
    of "scrollview": ident("newScrollView")
    of "listview": ident("newListView")
    of "tableview": ident("newTableView")
    of "dropdown": ident("newDropDown")
    of "calendar": ident("newCalendar")
    of "calendarview": ident("newCalendarView")
    of "treeview": ident("newTreeView")
    else: ident("newComponent")

    let curVarIdent = ident(curVar)
    var stmts = newStmtList()
    stmts.add newVarStmt(curVarIdent, newCall(ctorIdent))

    if node.attrs != nil:
      for k, v in node.attrs:
        case k
        of "id":
          stmts.add newAssignment(newDotExpr(curVarIdent, ident("id")), newStrLitNode(v))
          namedComponents.add((id: v, typeName: compType, varName: curVar))
        of "text":
          if v.startsWith("${") and v.endsWith("}"):
            let inner = v[2 .. ^2].strip()
            let parts = inner.split('.')
            if parts.len == 2:
              bindings.add((targetVar: curVar, targetProp: "text", sourceId: parts[0], sourceProp: parts[1]))
          elif v.startsWith("{{") and v.endsWith("}}"):
            languageBindings.add((targetVar: curVar, targetProp: "text", stringId: v[2 .. ^2].strip()))
          else:
            stmts.add newAssignment(newDotExpr(curVarIdent, ident("text")), newStrLitNode(v))
        of "width":
          if not v.endsWith('%'):
            stmts.add newAssignment(newDotExpr(curVarIdent, ident("width")), newFloatLitNode(parseFloat(v)))
        of "height":
          if not v.endsWith('%'):
            stmts.add newAssignment(newDotExpr(curVarIdent, ident("height")), newFloatLitNode(parseFloat(v)))
        of "styleNames", "styleName":
          stmts.add newAssignment(newDotExpr(curVarIdent, ident("styleNames")), newStrLitNode(v))
        of "style":
          stmts.add newCall(newDotExpr(curVarIdent, ident("applyInlineStyle")), newStrLitNode(v))
        else: discard

    # Recursively process children
    for child in node:
      if child.kind == xnElement:
        let childAst = processXml(child, curVar)
        if childAst.kind != nnkNilLit:
          stmts.add newCall(ident("addComponent"), curVarIdent, childAst)

    stmts.add curVarIdent
    result = newBlockStmt(stmts)

  let rootAst = processXml(xml, "")
  var finalStmts = newStmtList()
  let rootSym = genSym(nskLet, "rootView")
  finalStmts.add newLetStmt(rootSym, rootAst)

  # Wire property and localization bindings
  for b in bindings:
    let srcIdLit = newStrLitNode(b.sourceId)
    let srcPropLit = newStrLitNode(b.sourceProp)
    let tgtPropLit = newStrLitNode(b.targetProp)
    let tgtVarIdent = ident(b.targetVar)
    finalStmts.add quote do:
      let src = `rootSym`.findComponent[Component](`srcIdLit`, recursive = true)
      if not src.isNil:
        bindComponentProperty(src, `srcPropLit`, `tgtVarIdent`, `tgtPropLit`)

  for lb in languageBindings:
    let strIdLit = newStrLitNode(lb.stringId)
    let tgtPropLit = newStrLitNode(lb.targetProp)
    let tgtVarIdent = ident(lb.targetVar)
    finalStmts.add quote do:
      locale_manager.instance().registerComponent(`tgtVarIdent`, `tgtPropLit`, `strIdLit`)

  finalStmts.add rootSym
  result = newBlockStmt(finalStmts)
