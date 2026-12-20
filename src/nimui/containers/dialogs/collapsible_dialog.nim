## Dialog whose title bar has a minimise/maximise toggle that collapses the body (port of CollapsibleDialog).

import ./dialog
import ../../core/component
import ../../core/composite_builder
import ../../components/image
import ../../events/mouse_event
import ../../events/ui_event
import ../../util/variant
import ../../behaviours/behaviour
import ../../behaviours/data_behaviour
export dialog

type
  CollapsibleDialog* = ref object of Dialog
  CollapsibleDialogBuilder* = ref object of CompositeBuilder
    minMaxButton*: Image
  CollapsibleMinimizedBehaviour* = ref object of DataBehaviour

proc minimized*(self: CollapsibleDialog): bool = self.behaviours.get("minimized").toBool()
proc `minimized=`*(self: CollapsibleDialog, v: bool) = self.behaviours.set("minimized", toVariant(v))

method validateData*(self: CollapsibleMinimizedBehaviour) =
  let dlg = CollapsibleDialog(self.component)
  let content = dlg.dialogContent
  let footerContainer = dlg.dialogFooterContainer
  let hasFooterComponents = dlg.dialogFooter.numComponents > 0
  let btn = findComponent[Image](dlg, "dialog-minmax-button")
  if btn.isNil: return
  var offset = content.height()
  if hasFooterComponents: offset += footerContainer.height()
  if self.value.toBool():
    btn.swapClass("dialog-maximize-button", "dialog-minimize-button")
    content.hidden = true
    footerContainer.hidden = true
    dlg.height = dlg.height() - offset
  else:
    btn.swapClass("dialog-minimize-button", "dialog-maximize-button")
    content.hidden = false
    footerContainer.hidden = not hasFooterComponents
    dlg.height = dlg.height() + offset

method onReady*(self: CollapsibleDialogBuilder) =
  let dlg = CollapsibleDialog(self.component)
  self.minMaxButton = newImage()
  self.minMaxButton.id = "dialog-minmax-button"
  self.minMaxButton.addClass("dialog-minimize-button")
  self.minMaxButton.registerEvent(EventClick, proc(e: MouseEvent) = dlg.minimized = not dlg.minimized)
  discard dlg.dialogTitle.addComponent(self.minMaxButton)
  dlg.dialogTitle.setComponentIndex(self.minMaxButton, 1)

proc newCollapsibleDialog*(titleText: string = "Dialog"): CollapsibleDialog =
  result = CollapsibleDialog()
  result.compositeBuilderFactory = proc(c: Component): CompositeBuilder = CollapsibleDialogBuilder(component: c)
  result.initDialogBase()
  result.addTypeClasses("CollapsibleDialog", "Dialog", "DialogBase", "Box")
  result.behaviours.register("minimized", proc(c: ComponentRoot): Behaviour =
    let b = CollapsibleMinimizedBehaviour(); b.initBehaviour(c); b, toVariant(false))
  result.behaviours.applyDefaults()
  result.title = titleText
  let selfRef = result
  selfRef.registerEvent(EventDialogClosed, proc(e: DialogEvent) =
    if not selfRef.onClosedCallback.isNil: selfRef.onClosedCallback(e.button))
