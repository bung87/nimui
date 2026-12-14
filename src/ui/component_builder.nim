## Compile-time and runtime declarative builder macros constructing Component trees from XML markup.

import std/macros
import std/[xmltree, xmlparser]
import ./core/component
import ./runtime_component_builder
import ./macros/ast_helpers

macro buildComponent*(xmlCode: static string): untyped =
  ## Parses static XML string literal at compile time into an optimized, zero-reflection component tree.
  let xml = parseXml(xmlCode)
  parseComponentAst(xml)

macro buildComponentFromFile*(filePath: static string): untyped =
  ## Reads XML layout file from disk at compile time and expands into native component instantiations.
  let content = staticRead(filePath)
  let xml = parseXml(content)
  parseComponentAst(xml)

proc loadComponentFromString*(xmlData: string): Component {.inline.} =
  ## Dynamic runtime XML layout builder.
  runtime_component_builder.fromString(xmlData)
