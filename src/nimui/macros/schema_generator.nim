## Generates W3C XML Schema (.xsd) files from component metadata for IDE autocompletion.

import std/[strutils, tables, os]
import ../util/rtti
import ../core/component_class_map

type
  SchemaAttribute* = object
    name*: string
    attrType*: string
    documentation*: string

  SchemaComplexType* = object
    name*: string
    extension*: string
    attributes*: seq[SchemaAttribute]

  SchemaElement* = object
    name*: string
    elemType*: string
    documentation*: string

  Schema* = ref object
    elements*: seq[SchemaElement]
    complexTypes*: seq[SchemaComplexType]

proc newSchema*(): Schema =
  Schema(elements: @[], complexTypes: @[])

proc writeTo*(self: SchemaAttribute, sb: var string, indentLevel: int = 2) =
  let pad = repeat("    ", indentLevel)
  sb.add(pad & "<xs:attribute name=\"" & self.name & "\" type=\"" & self.attrType & "\">\n")
  if self.documentation.len > 0:
    sb.add(pad & "    <xs:annotation>\n")
    sb.add(pad & "        <xs:documentation>" & self.documentation & "</xs:documentation>\n")
    sb.add(pad & "    </xs:annotation>\n")
  sb.add(pad & "</xs:attribute>\n")

proc writeTo*(self: SchemaComplexType, sb: var string) =
  sb.add("    <xs:complexType name=\"" & self.name & "\">\n")
  if self.extension.len == 0:
    sb.add("        <xs:sequence>\n")
    sb.add("            <xs:any maxOccurs=\"unbounded\" minOccurs=\"0\" processContents=\"lax\" />\n")
    sb.add("        </xs:sequence>\n")
    for a in self.attributes:
      a.writeTo(sb, 2)
  else:
    sb.add("        <xs:complexContent>\n")
    sb.add("            <xs:extension base=\"" & self.extension & "\">\n")
    sb.add("                <xs:sequence>\n")
    sb.add("                    <xs:any maxOccurs=\"unbounded\" minOccurs=\"0\" processContents=\"lax\" />\n")
    sb.add("                </xs:sequence>\n")
    for a in self.attributes:
      a.writeTo(sb, 4)
    sb.add("            </xs:extension>\n")
    sb.add("        </xs:complexContent>\n")
  sb.add("    </xs:complexType>\n\n")

proc writeTo*(self: SchemaElement, sb: var string) =
  sb.add("    <xs:element name=\"" & self.name & "\" type=\"" & self.elemType & "\">\n")
  if self.documentation.len > 0:
    sb.add("        <xs:annotation>\n")
    sb.add("            <xs:documentation>" & self.documentation & "</xs:documentation>\n")
    sb.add("        </xs:annotation>\n")
  sb.add("    </xs:element>\n\n")

proc write*(self: Schema, filePath: string) =
  var sb = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"
  sb.add("<xs:schema xmlns:xs=\"http://www.w3.org/2001/XMLSchema\">\n")

  for elem in self.elements:
    elem.writeTo(sb)

  for ct in self.complexTypes:
    ct.writeTo(sb)

  sb.add("</xs:schema>\n")
  writeFile(filePath, sb)

proc buildComponentsSchema*(outputPath: string = "ui_schema.xsd") =
  ## Generates a complete XML Schema (XSD) from all registered components and properties.
  let schema = newSchema()

  for alias in component_class_map.list():
    let elem = SchemaElement(
      name: alias,
      elemType: alias & "Type",
      documentation: "Component " & alias
    )
    schema.elements.add(elem)

    var ct = SchemaComplexType(
      name: alias & "Type",
      extension: "ComponentType",
      attributes: @[]
    )

    # Standard attributes
    ct.attributes.add(SchemaAttribute(name: "id", attrType: "xs:string", documentation: "Unique identifier"))
    ct.attributes.add(SchemaAttribute(name: "width", attrType: "xs:string", documentation: "Component width"))
    ct.attributes.add(SchemaAttribute(name: "height", attrType: "xs:string", documentation: "Component height"))
    ct.attributes.add(SchemaAttribute(name: "text", attrType: "xs:string", documentation: "Text value"))
    ct.attributes.add(SchemaAttribute(name: "style", attrType: "xs:string", documentation: "Inline styles"))
    ct.attributes.add(SchemaAttribute(name: "styleNames", attrType: "xs:string", documentation: "CSS classes"))

    schema.complexTypes.add(ct)

  schema.write(outputPath)
