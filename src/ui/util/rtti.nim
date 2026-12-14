## Component property typing and reflection registry.

import std/[strutils, tables, options]

type
  RTTIProperty* = object
    propertyName*: string
    propertyType*: string

  RTTIEntry* = object
    superClass*: string
    properties*: Table[string, RTTIProperty]

var gClassInfo: Table[string, RTTIEntry] = initTable[string, RTTIEntry]()

proc addClassProperty*(className, propName, propType: string) =
  let cName = className.toLowerAscii()
  let pName = propName.toLowerAscii()
  let pType = propType.toLowerAscii()

  if not gClassInfo.hasKey(cName):
    gClassInfo[cName] = RTTIEntry(superClass: "", properties: initTable[string, RTTIProperty]())

  gClassInfo[cName].properties[pName] = RTTIProperty(
    propertyName: pName,
    propertyType: pType
  )

proc setSuperClass*(className, superClassName: string) =
  let cName = className.toLowerAscii()
  let sName = superClassName.toLowerAscii()
  if not gClassInfo.hasKey(cName):
    gClassInfo[cName] = RTTIEntry(superClass: sName, properties: initTable[string, RTTIProperty]())
  else:
    gClassInfo[cName].superClass = sName

proc hasSuperClass*(className, superClassName: string): bool =
  var cur = className.toLowerAscii()
  let target = superClassName.toLowerAscii()
  if cur == target: return true
  while gClassInfo.hasKey(cur) and gClassInfo[cur].superClass.len > 0:
    cur = gClassInfo[cur].superClass
    if cur == target: return true
  false

proc getClassProperty*(className, propertyName: string): Option[RTTIProperty] =
  var cur = className.toLowerAscii()
  let targetProp = propertyName.toLowerAscii()
  while gClassInfo.hasKey(cur):
    let entry = gClassInfo[cur]
    if entry.properties.hasKey(targetProp):
      return some(entry.properties[targetProp])
    if entry.superClass.len == 0: break
    cur = entry.superClass
  none(RTTIProperty)
