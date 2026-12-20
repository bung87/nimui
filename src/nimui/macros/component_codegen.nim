## Compile-time macro engine automating component construction, behaviour binding,
## style property generation, and runtime reflection metadata.

import std/macros
import std/[strutils, tables]
import ../util/rtti
import ../util/event_info
import ../core/component_class_map
import ../styles/style
import ../behaviours/behaviour
import ../behaviours/behaviours
import ./class_builder

macro uiEvent*(typeDef: untyped): untyped =
  ## Macro scanning an Event class definition to register event constants in EventInfo.nameToType.
  result = newStmtList()
  result.add(typeDef)

  let typeName = repr(typeDef[0][1])
  for section in typeDef:
    if section.kind == nnkConstSection:
      for constDef in section:
        let constName = repr(constDef[0])
        let eventVal = repr(constDef[2]).strip(chars = {'"'})
        let regCall = quote do:
          event_info.nameToType[`eventVal`] = `typeName`
          event_info.nameToType["on" & `eventVal`] = `typeName`
        result.add(regCall)

macro uiData*(typeDef: untyped): untyped =
  ## Synthesizes observable data models with reactive change notification dispatchers.
  result = newStmtList()
  result.add(typeDef)

  let typeName = repr(typeDef[0][1])
  let procName = ident("notifyDataChanged")

  result.add quote do:
    proc `procName`*(self: `typeName`, callback: proc() {.closure.}) =
      if not callback.isNil:
        callback()

macro uiComponent*(typeDef: untyped): untyped =
  ## Core component macro synthesizing getters, setters, behaviour bindings,
  ## style properties, clone routines, and RTTI registration.
  result = newStmtList()
  result.add(typeDef)

  let builder = newClassBuilder(typeDef[0])
  let compName = builder.name
  let compIdent = ident(compName)

  # Auto-register in ComponentClassMap
  let alias = compName.toLowerAscii()
  result.add quote do:
    component_class_map.register(`alias`, `compName`)

  # Synthesize Style Properties
  for propName in ["color", "backgroundColor", "fontSize", "padding", "margin", "borderSize"]:
    let pIdent = ident(propName)
    let pNameLit = newStrLitNode(propName)

    result.add quote do:
      proc `pIdent`*(self: `compIdent`): Option[float] =
        if not self.customStyleRaw.isNil and self.customStyle.`pIdent`.isSome:
          return self.customStyle.`pIdent`
        if not self.style.isNil and self.style.`pIdent`.isSome:
          return self.style.`pIdent`
        none(float)

      proc `pIdent=`*(self: `compIdent`, val: float) =
        if self.customStyleRaw.isNil:
          self.customStyle = newStyle()
        self.customStyle.`pIdent` = some(val)
        self.invalidateComponentStyle()

      rtti.addClassProperty(`compName`, `pNameLit`, "float")

  # Synthesize cloneComponent method
  result.add quote do:
    method cloneComponent*(self: `compIdent`): Component =
      let c = newComponent()
      c.id = self.id
      c.width = self.width()
      c.height = self.height
      if not self.customStyleRaw.isNil:
        c.customStyle = self.customStyle.clone()
      for child in self.childComponents:
        discard c.addComponent(child.cloneComponent())
      c
