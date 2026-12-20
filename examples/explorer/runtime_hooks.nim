## Lets ported views load other embedded XML resources (the Haxe code uses `new SomeView()` with @:build XML).
import ../../src/nimui/core/component
import ../../src/nimui/runtime_component_builder
import ./data

proc fromXmlResource*(path: string): Component =
  let xml = resourceText(path)
  if xml.len == 0: raise newException(KeyError, "no embedded xml resource " & path)
  fromString(xml)
