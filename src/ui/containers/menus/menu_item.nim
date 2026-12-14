## Clickable menu item displaying optional icon, label, shortcut text, and expandable submenu arrows.

import std/options
import ../../core/component
export component
import ../../core/composite_builder
import ../../containers/box
import ../../containers/hbox
import ../../components/label
import ../../components/image
import ../../layouts/horizontal_layout
import ../../layouts/layout as layoutMod
import ../../styles/style
import ../../util/variant
import ../../events/mouse_event
import ../../events/events
import ../../behaviours/behaviour
import ../../behaviours/data_behaviour
export horizontal_layout
export data_behaviour

type
  MenuItem* = ref object of Box
    shortcutTextVal*: string
    expandableVal*: bool

  MenuItemLayout* = ref object of HorizontalLayout

# --- forward declarations (auto) ---
method resizeChildren*(self: MenuItemLayout)
proc expandable*(self: MenuItem): bool {.inline.}
proc `expandable=`*(self: MenuItem, val: bool)
proc newMenuItemLayout*(): MenuItemLayout =
  result = MenuItemLayout()
  result.calcFullWidths = true
  result.roundFullWidths = true

method resizeChildren*(self: MenuItemLayout) =
  procCall self.HorizontalLayout.resizeChildren()
  let cont = findComponent[HBox](self.component, "menuitem-container")
  let lbl = findComponent[Label](self.component, "menuitem-label")
  if not cont.isNil and self.component.percentWidth.isSome:
    cont.percentWidth = 100.0
  if not lbl.isNil and self.component.percentWidth.isSome:
    lbl.percentWidth = 100.0

type
  MenuItemBuilder* = ref object of CompositeBuilder

proc newMenuItemBuilder*(mi: MenuItem): MenuItemBuilder =
  MenuItemBuilder(component: mi)

method create*(self: MenuItemBuilder) =
  let box = newHBox()
  box.id = "menuitem-container"
  box.verticalAlign = "center"

  let lbl = newLabel()
  lbl.id = "menuitem-label"
  lbl.addClass("menuitem-label")
  discard box.addComponent(lbl)

  let shortcut = newLabel()
  shortcut.id = "menuitem-shortcut-label"
  shortcut.addClass("menuitem-shortcut-label")
  discard box.addComponent(shortcut)

  discard self.component.addComponent(box)

type
  MenuItemTextBehaviour* = ref object of DataBehaviour

method validateData*(self: MenuItemTextBehaviour) =
  let lbl = findComponent[Label](self.component, "menuitem-label")
  if not lbl.isNil:
    lbl.text = self.value.toString()

type
  MenuItemIconBehaviour* = ref object of DataBehaviour

method validateData*(self: MenuItemIconBehaviour) =
  var ico = findComponent[Image](self.component, "menuitem-icon")
  if self.value.isNull or self.value.toString().len == 0:
    if not ico.isNil:
      discard self.component.removeComponent(ico)
    return

  if ico.isNil:
    ico = newImage()
    ico.id = "menuitem-icon"
    ico.addClass("menuitem-icon")
    discard self.component.addComponentAt(ico, 0)
  ico.resource = self.value

type
  MenuItemShortcutBehaviour* = ref object of DataBehaviour
  MenuItemExpandableBehaviour* = ref object of DataBehaviour

method validateData*(self: MenuItemShortcutBehaviour) =
  let lbl = findComponent[Label](self.component, "menuitem-shortcut-label")
  if not lbl.isNil: lbl.text = self.value.toString()

method validateData*(self: MenuItemExpandableBehaviour) =
  MenuItem(self.component).expandable = self.value.toBool()

proc registerMenuItemExtras*(self: MenuItem) =
  self.behaviours.register("shortcutText", proc(c: ComponentRoot): Behaviour =
    let b = MenuItemShortcutBehaviour(); b.initBehaviour(c); b)
  self.behaviours.register("expandable", proc(c: ComponentRoot): Behaviour =
    let b = MenuItemExpandableBehaviour(); b.initBehaviour(c); b)

proc registerMenuItemHover*(self: MenuItem) =
  let selfRef = self
  selfRef.registerEvent(EventMouseOver, proc(e: MouseEvent) = selfRef.addClass(":hover", true, true))
  selfRef.registerEvent(EventMouseOut, proc(e: MouseEvent) = selfRef.removeClass(":hover", true, true))

method applyStyle*(self: MenuItemBuilder, style: Style) =
  if style.isNil: return
  let lbl = findComponent[Label](self.component, "menuitem-label")
  if lbl.isNil: return
  let cs = lbl.customStyle
  cs.color = style.color; cs.fontName = style.fontName; cs.fontSize = style.fontSize
  cs.cursor = style.cursor; cs.textAlign = style.textAlign; cs.fontBold = style.fontBold
  lbl.invalidateComponentStyle()

proc newMenuItem*(text: string = "", icon: Variant = newVariant(), shortcut: string = ""): MenuItem =
  result = MenuItem(
    shortcutTextVal: shortcut,
    expandableVal: false
  )
  result.layoutFactory = proc(): Layout = newMenuItemLayout()
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder = newMenuItemBuilder(MenuItem(c))
  result.initComponent("MenuItem", "Box")
  result.addTypeClasses("MenuItem", "Box")

  result.behaviours.register("text", proc(c: ComponentRoot): Behaviour =
    let b = MenuItemTextBehaviour(); b.initBehaviour(c); b
  )
  result.behaviours.register("icon", proc(c: ComponentRoot): Behaviour =
    let b = MenuItemIconBehaviour(); b.initBehaviour(c); b
  )

  result.registerMenuItemExtras()
  result.registerMenuItemHover()

  if text.len > 0: result.text = text
  if not icon.isNull: result.behaviours.set("icon", icon)
  if shortcut.len > 0:
    let sc = findComponent[Label](result, "menuitem-shortcut-label")
    if not sc.isNil: sc.text = shortcut

proc expandable*(self: MenuItem): bool {.inline.} = self.expandableVal
proc `expandable=`*(self: MenuItem, val: bool) =
  if self.expandableVal == val: return
  self.expandableVal = val
  var arrow = findComponent[Image](self, "menuitem-expandable")
  if val and arrow.isNil:
    arrow = newImage()
    arrow.id = "menuitem-expandable"
    arrow.addClass("menuitem-expandable")
    discard self.addComponent(arrow)
  elif not val and not arrow.isNil:
    discard self.removeComponent(arrow)
