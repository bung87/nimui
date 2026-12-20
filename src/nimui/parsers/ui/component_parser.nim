## XML component parser transforming markup into a ComponentInfo hierarchy.

import std/[xmltree, xmlparser, strtabs, strutils, options, tables]
import ../ordered_xml
import ./ui_ast
import ./resolvers/resource_resolver

type
  ComponentParser* = ref object

proc newComponentParser*(): ComponentParser = ComponentParser()

proc parseXmlNode(node: XmlNode, parent: ComponentInfo, resolver: ResourceResolver): ComponentInfo =
  if node.kind != xnElement: return nil
  result = newComponentInfo()
  result.parent = parent
  # namespace prefixes (core:canvas, some_ns:canvas) only qualify the tag; every prefix maps to the toolkit
  var tagName = node.tag
  let colon = tagName.find(':')
  if colon >= 0:
    result.namespace = tagName[0 ..< colon]
    tagName = tagName[colon + 1 .. ^1]
  result.`type` = tagName.toLowerAscii().replace("-", "")

  if node.attrs != nil:
    for k, v in node.orderedAttrs:
      if k == OrderKey: continue
      case k
      of "id": result.id = v
      of "text": result.text = v
      of "width":
        if v.endsWith('%'):
          try: result.percentWidth = some(parseFloat(v[0 .. ^2]))
          except ValueError: discard
        else:
          try: result.width = some(parseFloat(v))
          except ValueError: discard
      of "height":
        if v.endsWith('%'):
          try: result.percentHeight = some(parseFloat(v[0 .. ^2]))
          except ValueError: discard
        else:
          try: result.height = some(parseFloat(v))
          except ValueError: discard
      of "left":
        try: result.left = some(parseFloat(v)) except ValueError: discard
      of "top":
        try: result.top = some(parseFloat(v)) except ValueError: discard
      of "percentWidth":
        try: result.percentWidth = some(parseFloat(v.strip(chars = {'%', ' '}))) except ValueError: discard
      of "percentHeight":
        try: result.percentHeight = some(parseFloat(v.strip(chars = {'%', ' '}))) except ValueError: discard
      of "styleNames", "styleName": result.styleNames = v
      of "style": result.style = v
      of "layout", "layoutName": result.layoutName = v
      of "direction": result.direction = v
      of "condition": result.condition = v
      of "validator", "validators":
        for part in v.split(','):
          let t = part.strip()
          if t.len > 0: result.validators.add ValidatorInfo(`type`: t)
      else:
        result.properties[k] = v

  if result.text.len == 0 and node.len == 1 and node[0].kind == xnText:
    result.text = node[0].text.strip()

  for child in node:
    if child.kind == xnElement:
      case child.tag
      of "style":
        result.styles.add(ComponentStyleInfo(scope: "global", style: child.innerText.strip()))
      of "script":
        result.scriptlets.add(child.innerText.strip())
      of "validator":
        var vi = ValidatorInfo(`type`: "")
        if child.attrs != nil:
          for k, v in child.orderedAttrs:
            if k == OrderKey: continue
            if k == "type": vi.`type` = v
            else: vi.properties[k] = v
        if vi.`type`.len > 0: result.validators.add vi
      of "data":
        result.data = child.innerText.strip()
        for it in child:
          if it.kind != xnElement: continue
          var rec = initTable[string, string]()
          rec["id"] = it.tag     # Haxe DataSourceFactory.xml2Object: id = node name (attributes may override)
          if it.attrs != nil:
            for k, v in it.orderedAttrs:
              if k != OrderKey: rec[k] = v
          if not rec.hasKey("text") and it.len == 1 and it[0].kind == xnText:
            rec["text"] = it[0].text.strip()
          result.dataItems.add rec
      else:
        let ci = parseXmlNode(child, result, resolver)
        if not ci.isNil:
          result.children.add(ci)

proc parse*(self: ComponentParser, data: string, resolver: ResourceResolver = nil): ComponentInfo =
  if data.strip().len == 0: return nil
  let xml = parseXmlOrdered(data)
  parseXmlNode(xml, nil, resolver)
