## Generates Haxe-style `@:style` properties on Component: getter reads the computed style,
## setter writes into customStyle and invalidates style (and layout for layout props).
import std/[macros, options]
import ./component_base
import ../styles/style

proc ensureCustomStyle*(c: ComponentBase): Style =
  if c.customStyleRaw.isNil: c.customStyle = newStyle()
  c.customStyle

macro defStyleProps*(specs: untyped): untyped =
  ## specs: (name, Type, default, layout:bool) ...
  result = newStmtList()
  for spec in specs:
    let name = spec[0]
    let ty = spec[1]
    let def = spec[2]
    let layout = spec[3]
    let setName = newTree(nnkAccQuoted, ident(name.strVal & "="))
    result.add quote do:
      proc `name`*(self: Component): `ty` =
        if not self.customStyleRaw.isNil and self.customStyle.`name`.isSome:
          return self.customStyle.`name`.get()
        if not self.style.isNil and self.style.`name`.isSome:
          return self.style.`name`.get()
        `def`
      proc `setName`*(self: Component, v: `ty`) =
        ensureCustomStyle(self).`name` = some(v)
        self.invalidateComponentStyle()
        if `layout`: self.invalidateComponentLayout()

defStyleProps:
  (opacity, float, 1.0, false)
  (color, int, 0, false)
  (backgroundColor, int, 0, false)
  (backgroundColorEnd, int, 0, false)
  (borderColor, int, 0, false)
  (borderSize, float, 0.0, true)
  (borderRadius, float, 0.0, false)
  (paddingLeft, float, 0.0, true)
  (paddingRight, float, 0.0, true)
  (paddingTop, float, 0.0, true)
  (paddingBottom, float, 0.0, true)
  (marginLeft, float, 0.0, true)
  (marginRight, float, 0.0, true)
  (marginTop, float, 0.0, true)
  (marginBottom, float, 0.0, true)
  (horizontalSpacing, float, 0.0, true)
  (verticalSpacing, float, 0.0, true)
  (fontSize, float, 14.0, true)
  (fontName, string, "", true)
  (fontBold, bool, false, true)
  (fontItalic, bool, false, true)
  (textAlign, string, "left", false)
  (horizontalAlign, string, "left", true)
  (verticalAlign, string, "top", true)
  (cursor, string, "", false)
  (clip, bool, false, false)
  (iconPosition, string, "left", true)
  (contentWidth, float, 0.0, true)
  (contentHeight, float, 0.0, true)
