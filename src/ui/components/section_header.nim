## Categorical content separator pairing section header text with a horizontal rule.

import ../containers/vbox
import ../layouts/vertical_layout
import ../layouts/layout as layoutMod
import ../styles/style
import ../components/label
import ../components/horizontal_rule
import ../core/composite_builder
import ../behaviours/behaviour
import ../behaviours/data_behaviour
import ../util/variant
export data_behaviour
export vbox

type
  SectionHeader* = ref object of VBox

  SectionHeaderBuilder* = ref object of CompositeBuilder

proc newSectionHeader*(text: string = ""): SectionHeader

type
  SectionHeaderTextBehaviour* = ref object of DataBehaviour

# --- forward declarations (auto) ---
method validateData*(self: SectionHeaderTextBehaviour)
method create*(self: SectionHeaderBuilder)
method validateData*(self: SectionHeaderTextBehaviour) =
  let lbl = findComponent[Label](self.component, "")
  if not lbl.isNil:
    lbl.text = self.value.toString()

proc newSectionHeaderBuilder*(sh: SectionHeader): SectionHeaderBuilder =
  SectionHeaderBuilder(component: sh)

method create*(self: SectionHeaderBuilder) =
  let lbl = newLabel("Section Header")
  discard self.component.addComponent(lbl)

  let rule = newHorizontalRule()
  rule.addClasses(["section-line", "line"])
  discard self.component.addComponent(rule)

method applyStyle*(self: SectionHeaderBuilder, style: Style) =
  if style.isNil: return
  let lbl = findComponent[Label](self.component, "", false)
  if lbl.isNil: return
  let cs = lbl.customStyle
  cs.color = style.color; cs.fontName = style.fontName; cs.fontSize = style.fontSize
  cs.cursor = style.cursor; cs.textAlign = style.textAlign; cs.fontBold = style.fontBold
  cs.fontUnderline = style.fontUnderline; cs.fontItalic = style.fontItalic
  lbl.invalidateComponentStyle()

proc newSectionHeader*(text: string = ""): SectionHeader =
  result = SectionHeader()
  result.layoutFactory = proc(): Layout = newVerticalLayout()
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder = newSectionHeaderBuilder(SectionHeader(c))
  result.initComponent("SectionHeader", "VBox", "Box")
  result.addTypeClasses("SectionHeader", "VBox", "Box")
  Box(result).registerBoxBehaviours()

  result.behaviours.register("text", proc(c: ComponentRoot): Behaviour =
    let b = SectionHeaderTextBehaviour(); b.initBehaviour(c); b
  )
  if text.len > 0: result.text = text
