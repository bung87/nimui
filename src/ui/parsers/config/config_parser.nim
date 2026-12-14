## XML configuration parser converting module attributes and sections into GenericConfig trees.

import std/[xmltree, xmlparser, strtabs, strutils, tables]
import ../../util/generic_config

type
  ConfigParser* = ref object of RootObj

proc parseNode(node: XmlNode, parent: GenericConfig, defines: StringTableRef) =
  if node.kind != xnElement: return
  if node.attrs != nil and node.attrs.hasKey("if"):
    let cond = "haxeui_" & node.attrs["if"]
    if not defines.hasKey(cond): return

  let group = parent.addSection(node.tag)
  if node.attrs != nil:
    for k, v in node.attrs:
      group.values[k] = v

  for child in node:
    if child.kind == xnElement:
      parseNode(child, group, defines)

method parse*(self: ConfigParser, data: string, defines: StringTableRef = newStringTable()): GenericConfig {.base.} =
  result = newGenericConfig()
  if data.strip().len == 0: return
  try:
    let xml = parseXml(data)
    for child in xml:
      if child.kind == xnElement:
        parseNode(child, result, defines)
  except Exception: discard
