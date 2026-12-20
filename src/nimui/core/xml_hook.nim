## Lets components that Haxe defines with `@:xml(...)` build their child tree from an XML string without importing the
## runtime builder (which imports every component). runtime_component_builder installs the real implementation.
import ./component_base

var buildComponentFromXml*: proc(xml: string): Component {.closure.} = nil

proc buildXml*(xml: string): Component =
  if buildComponentFromXml.isNil:
    raise newException(ValueError, "XML builder not installed: import runtime_component_builder (e.g. via component_class_map)")
  buildComponentFromXml(xml)
