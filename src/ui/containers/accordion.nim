## Collapsible multi-pane accordion container showing one animated section panel at a time.

import std/options
import ../core/component
export component
import ../core/composite_builder
import ../containers/vbox
import ../layouts/vertical_layout
import ../components/button
import ../events/ui_event
import ../events/mouse_event
import ../behaviours/behaviour
import ../behaviours/default_behaviour
import ../util/variant
import ../call_later
import ../events/event_type
import ../events/animation_event
export default_behaviour

type
  Accordion* = ref object of VBox
    pageIndexVal*: int
    selectedPage*: Component

  AccordionBuilder* = ref object of CompositeBuilder

type
  AccordionPageIndexBehaviour* = ref object of DefaultBehaviour

# --- forward declarations (auto) ---
method set*(self: AccordionPageIndexBehaviour, value: Variant)
method addComponent*(self: AccordionBuilder, child: Component): Component
proc newAccordion*(): Accordion

proc pageIndex*(self: Accordion): int {.inline.}
proc `pageIndex=`*(self: Accordion, idx: int) {.inline.}
proc accButtons(acc: Accordion): seq[Component] =
  for c in acc.childComponents:
    if c of Button: result.add c

proc pageFor(acc: Accordion, button: Component): Component =
  let i = acc.getComponentIndex(button) + 1
  if i >= 0 and i < acc.childComponents.len: acc.childComponents[i] else: nil

proc forwardOnce(panel: Component, acc: Accordion, t: EventType[AnimationEvent]) =
  ## Haxe: panel.registerEvent(START, e -> {panel.unregisterEvents(START); accordion.dispatch(e)})
  var l: proc(e: AnimationEvent) {.closure.}
  l = proc(e: AnimationEvent) =
    panel.unregisterEvent(t, l)
    acc.dispatch(e)
  panel.registerEvent(t, l)

method set*(self: AccordionPageIndexBehaviour, value: Variant) =
  let acc = Accordion(self.component)
  let idx = value.toInt()
  if acc.pageIndexVal == idx: return
  procCall self.DefaultBehaviour.set(value)
  acc.pageIndexVal = idx
  if idx == -1: return
  let buttons = acc.accButtons()
  if idx >= buttons.len: return
  let button = Button(buttons[idx])
  let panel = acc.pageFor(button)
  if panel.isNil: return
  panel.forwardOnce(acc, EventAnimationStart)
  panel.forwardOnce(acc, EventAnimationEnd)
  panel.swapClass(":expanded", ":collapsed")
  panel.show()
  acc.selectedPage = panel
  button.selected = true
  for b in buttons:
    if b != Component(button):
      let tempPanel = acc.pageFor(b)
      Button(b).selected = false
      if not tempPanel.isNil: tempPanel.swapClass(":collapsed", ":expanded")
  acc.dispatch(newUIEvent(EventChange))

proc newAccordionBuilder*(acc: Accordion): AccordionBuilder =
  AccordionBuilder(component: acc)

method onReady*(self: AccordionBuilder) =
  for c in self.component.childComponents: c.animatable = true

proc onButtonChanged(acc: Accordion, e: UIEvent) =
  let buttons = acc.accButtons()
  let button = Button(e.target)
  let index = buttons.find(Component(button))
  if button.selected:
    if index == acc.pageIndexVal: return
    acc.pageIndex = index
  elif index == acc.pageIndexVal:
    button.selected = true

method addComponent*(self: AccordionBuilder, child: Component): Component =
  if not child.hasClass("accordion-button") and not child.hasClass("accordion-page"):
    let acc = Accordion(self.component)
    let btn = newButton(child.text)
    btn.addClass("accordion-button")
    btn.toggle = true
    if child.id.len > 0: btn.id = child.id & "Button"
    discard acc.addComponent(btn)
    if child.disabled: btn.disabled = true
    if not acc.isReady:
      child.animatable = false
    else:
      child.animatable = false
      callLater(proc() = child.animatable = true)
    child.percentWidth = 100.0
    child.addClass("accordion-page")
    let c = acc.addComponent(child)
    if acc.pageIndexVal == -1:
      child.percentHeight = 100.0
      acc.pageIndex = 0
    else:
      child.hide()
    child.onAnimationEnd = proc(e: AnimationEvent) =
      if e.target.hasClass(":collapsed"): e.target.hide()
    btn.registerEvent(EventChange, proc(e: UIEvent) = acc.onButtonChanged(e))
    return (if c.isNil: child else: c)
  procCall self.CompositeBuilder.addComponent(child)

proc registerAccordionBehaviours*(self: Accordion) =
  self.behaviours.register("pageIndex", proc(c: ComponentRoot): Behaviour =
    let b = AccordionPageIndexBehaviour(); b.initBehaviour(c); b
  , toVariant(-1))

proc newAccordion*(): Accordion =
  result = Accordion(pageIndexVal: -1, selectedPage: nil)
  result.layoutFactory = proc(): Layout = newVerticalLayout()
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder = newAccordionBuilder(Accordion(c))
  result.initComponent("Accordion", "VBox", "Box")
  result.addTypeClasses("Accordion", "VBox", "Box")
  Box(result).registerBoxBehaviours()
  result.registerAccordionBehaviours()


proc pageIndex*(self: Accordion): int {.inline.} = self.pageIndexVal
proc `pageIndex=`*(self: Accordion, idx: int) {.inline.} =
  self.behaviours.set("pageIndex", toVariant(idx))
