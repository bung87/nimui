## Compile-time AST synthesis helpers generating component trees from XML declarations.

import std/strtabs
import std/macros
import std/[xmltree, xmlparser, strutils, options]

proc parseComponentAst*(node: XmlNode): NimNode =
  if node.kind != xnElement:
    return newNilLit()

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

  let varSym = genSym(nskVar, "comp")

  var stmts = newStmtList()
  stmts.add newVarStmt(varSym, newCall(ctorIdent))

  if node.attrs != nil:
    for k, v in node.attrs:
      case k
      of "id":
        stmts.add newAssignment(newDotExpr(varSym, ident("id")), newStrLitNode(v))
      of "text":
        stmts.add newAssignment(newDotExpr(varSym, ident("text")), newStrLitNode(v))
      of "width":
        if not v.endsWith('%'):
          stmts.add newAssignment(newDotExpr(varSym, ident("width")), newFloatLitNode(parseFloat(v)))
      of "height":
        if not v.endsWith('%'):
          stmts.add newAssignment(newDotExpr(varSym, ident("height")), newFloatLitNode(parseFloat(v)))
      else: discard

  # Children recursion
  for child in node:
    if child.kind == xnElement:
      let childAst = parseComponentAst(child)
      if childAst.kind != nnkNilLit:
        stmts.add newCall(ident("addComponent"), varSym, childAst)

  stmts.add varSym
  result = newBlockStmt(stmts)
