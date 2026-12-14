## Creates and populates DataSources from embedded XML tags or JSON arrays.

import std/[json, xmltree, xmlparser, strtabs, strutils]
import ../data/data_source
import ../data/array_data_source
import ../util/variant

type
  DataSourceFactory* = ref object

proc newDataSourceFactory*(): DataSourceFactory = DataSourceFactory()

proc fromString*(self: DataSourceFactory, data: string): DataSource[Variant] =
  result = newArrayDataSource[Variant]()
  let clean = data.strip()
  if clean.len == 0: return

  if clean.startsWith("<"):
    try:
      let xml = parseXml(clean)
      for child in xml:
        if child.kind == xnElement:
          var item = newVariant()
          if child.attrs != nil and child.attrs.hasKey("text"):
            item = toVariant(child.attrs["text"])
          elif child.attrs != nil and child.attrs.hasKey("value"):
            item = toVariant(child.attrs["value"])
          else:
            item = toVariant(child.innerText.strip())
          discard result.add(item)
    except Exception: discard
  elif clean.startsWith("["):
    try:
      let parsed = parseJson(clean)
      for elem in parsed:
        if elem.kind == JString:
          discard result.add(toVariant(elem.getStr()))
        elif elem.kind == JObject:
          if elem.hasKey("text"): discard result.add(toVariant(elem["text"].getStr()))
          elif elem.hasKey("value"): discard result.add(toVariant(elem["value"].getStr()))
    except Exception: discard
