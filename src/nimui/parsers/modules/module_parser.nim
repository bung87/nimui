## Parser reading module.xml descriptors into Module definitions.

import std/[xmltree, xmlparser, strtabs, tables, strutils]
import ./module

type
  ModuleParser* = ref object

proc newModuleParser*(): ModuleParser = ModuleParser()

proc parse*(self: ModuleParser, data: string, defines: StringTableRef = newStringTable()): Module =
  result = newModule()
  if data.strip().len == 0: return

  try:
    let xml = parseXml(data)
    if xml.attrs != nil:
      result.id = xml.attrs.getOrDefault("id")
      result.preloader = xml.attrs.getOrDefault("preloader")
      result.preloadList = xml.attrs.getOrDefault("preload")
      if xml.attrs.hasKey("priority"):
        try: result.priority = parseInt(xml.attrs["priority"])
        except ValueError: discard

    for node in xml:
      if node.kind != xnElement: continue
      case node.tag
      of "properties":
        for p in node:
          if p.kind == xnElement and p.tag == "property" and p.attrs != nil:
            result.properties.add(ModulePropertyEntry(
              name: p.attrs.getOrDefault("name"),
              value: p.attrs.getOrDefault("value")
            ))
      of "namespaces":
        for ns in node:
          if ns.kind == xnElement and ns.tag == "namespace" and ns.attrs != nil:
            result.namespaces[ns.attrs.getOrDefault("prefix")] = ns.attrs.getOrDefault("uri")
      else: discard
  except Exception: discard
