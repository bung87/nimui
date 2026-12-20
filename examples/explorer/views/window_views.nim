## Ports of DialogsView, WindowsView, WindowsMultipleManagersView and the windows in src/windows/*.hx.
import std/[strutils, options]
import ../../../src/nimui/containers/dialogs/dialog
import ../../../src/nimui/containers/dialogs/dialog_button
import ../../../src/nimui/containers/dialogs/collapsible_dialog
import ../../../src/nimui/containers/windows/window
import ../../../src/nimui/containers/windows/window_list
import ../../../src/nimui/containers/box
import ../../../src/nimui/containers/vbox
import ../../../src/nimui/animation/animation_tools
import ../../../src/nimui/notifications/notification_manager
import ../../../src/nimui/notifications/notification_data
import ../../../src/nimui/notifications/notification_type
import ../../../src/nimui/runtime_component_builder
import ../runtime_hooks
import ../data
import ../logger
import ../view_registry
import ./util

# ----------------------------------------------------------------------------------------------- dialogs
proc newMyCustomDialog(collapsible: bool): Dialog =
  var xml = resourceText("views/mycustomdialog.xml")
  if collapsible: xml = xml.replace("<dialog", "<collapsible-dialog").replace("</dialog>", "</collapsible-dialog>")
  result = Dialog(fromString(xml))
  result.buttons = DialogButtonCancel | DialogButton("Custom Button") | DialogButtonApply

proc newSimpleLoginDialog(): Dialog =
  let d = Dialog(fromXmlResource("views/simple-login-dialog.xml"))
  d.buttons = DialogButtonCancel | DialogButton("Login")
  d.defaultButton = "Login"
  let dlg = d
  d.validateDialogHook = proc(button: DialogButton, done: proc(valid: bool) {.closure.}) =
    var valid = true
    if string(button) == "Login":
      let username = find(dlg, "username")
      let password = find(dlg, "password")
      if username.text.len == 0:
        discard username.flash(); valid = false
      if password.text.len == 0:
        discard password.flash(); valid = false
      if not valid:
        discard notification_manager.instance().addNotification(NotificationData(
          title: "Problem Logging In", body: "There was a problem attempting to login, please try again.",
          `type`: NotificationType.Error))
        discard dlg.shake()
      else:
        discard notification_manager.instance().addNotification(NotificationData(
          title: "Log In Successful", body: "Login successful! Welcome " & username.text & "!",
          `type`: NotificationType.Success))
    done(valid)
  d

proc showLogged(d: Dialog, modal = true) =
  d.onDialogClosed(proc(btn: DialogButton) = logger.log("dialog closed: " & string(btn)))
  d.showDialog(modal)

proc dialogs(root: Component) =
  root.onClick("customModalDialog", proc(e: MouseEvent) = showLogged(newMyCustomDialog(false)))
  root.onClick("customNonModalDialog", proc(e: MouseEvent) = showLogged(newMyCustomDialog(false), false))
  root.onClick("collapsibleDialog", proc(e: MouseEvent) = showLogged(newMyCustomDialog(true), false))
  root.onClick("validatingDialog", proc(e: MouseEvent) = showLogged(newSimpleLoginDialog()))
  root.onClick("noTitleDialog", proc(e: MouseEvent) =
    let d = newSimpleLoginDialog()
    d.addClass("no-title")
    showLogged(d))

# ----------------------------------------------------------------------------------------------- windows
proc newSimpleFormWindow(): Window = Window(fromString("""<window title="Simple Form" width="350">
    <window-title width="100%"><color-picker-popup /></window-title>
    <grid width="100%">
        <label text="First Name:" verticalAlign="center" />
        <textfield placeholder="Enter First Name" width="100%" />
        <label text="Last Name:" verticalAlign="center" />
        <textfield placeholder="Enter Last Name" width="100%" />
    </grid>
    <window-footer width="100%">
        <dropdown width="100"><data><item text="Item 1" /><item text="Item 2" /><item text="Item 3" /><item text="Item 4" /><item text="Item 5" /><item text="Item 6" /><item text="Item 7" /><item text="Item 8" /><item text="Item 9" /></data></dropdown>
        <spacer width="100%" />
        <button text="Action1" />
        <button text="Action2" />
    </window-footer>
</window>"""))

proc newSimpleGraphWindow(): Window = Window(fromString("""<window title="Simple Graph" width="250" height="150">
    <mini-graph width="100%" height="100%" />
</window>"""))

proc newInlineDialogsWindow(): Window =
  let w = Window(fromString("""<window title="Inline Dialogs" width="400" height="300">
    <hbox>
        <button text="Info" onclick="messageBox('Info message content\n\nSomething else', 'Info', 'info')" icon="haxeui-core/styles/shared/info-large.png" iconPosition="top" />
        <button text="Question" onclick="messageBox('Question message content\n\nSomething else', 'Question', 'question')" icon="haxeui-core/styles/shared/question-large.png" iconPosition="top" />
        <button text="Warning" onclick="messageBox('Warning message content\n\nSomething else', 'Warning', 'warning')" icon="haxeui-core/styles/shared/warning-large.png" iconPosition="top" />
        <button text="Error" onclick="messageBox('Error message content\n\nSomething else', 'Error', 'error')" icon="haxeui-core/styles/shared/error-large.png" iconPosition="top" />
    </hbox>
    <button id="validatingDialog" text="Validating Dialog" />
</window>"""))
  let win = w
  find(w, "validatingDialog").registerEvent(EventClick, proc(e: MouseEvent) =
    let d = newSimpleLoginDialog()
    d.dialogParent = findComponent[Component](win, "windowContent", recursive = true)
    showLogged(d))
  w

proc open(wm: WindowManager, w: Window, left, top: float) =
  w.left = left
  w.top = top
  wm.addWindow(w)

proc windowsView(root: Component) =
  let wm = window.instance()
  wm.container = find(root, "windowContainer")
  root.onClick("openSimpleFormLink", proc(e: MouseEvent) = wm.open(newSimpleFormWindow(), 10, 80))
  root.onClick("openSimpleGraphLink", proc(e: MouseEvent) = wm.open(newSimpleGraphWindow(), 200, 100))
  root.onClick("openInlineDialogsLink", proc(e: MouseEvent) = wm.open(newInlineDialogsWindow(), 300, 10))
proc windowsHidden(root: Component) = window.instance().reset()

var gManagerA, gManagerB: WindowManager = nil

proc bindOpenLinks(root: Component, suffix: string, m: WindowManager) =
  root.onClick("openSimpleFormLink" & suffix, proc(e: MouseEvent) = m.open(newSimpleFormWindow(), 10, 80))
  root.onClick("openSimpleGraphLink" & suffix, proc(e: MouseEvent) = m.open(newSimpleGraphWindow(), 200, 100))
  root.onClick("openInlineDialogsLink" & suffix, proc(e: MouseEvent) = m.open(newInlineDialogsWindow(), 300, 10))

proc multipleManagers(root: Component) =
  gManagerA = newWindowManager(); gManagerA.container = find(root, "windowContainerA")
  WindowList(find(root, "windowListA")).windowManager = gManagerA
  gManagerB = newWindowManager(); gManagerB.container = find(root, "windowContainerB")
  WindowList(find(root, "windowListB")).windowManager = gManagerB
  bindOpenLinks(root, "A", gManagerA)     # (a helper: closures made in a loop body would share one `wm`)
  bindOpenLinks(root, "B", gManagerB)
proc multipleHidden(root: Component) =
  if not gManagerA.isNil: gManagerA.reset()
  if not gManagerB.isNil: gManagerB.reset()

proc registerWindowViews*() =
  registerView("DialogsView", dialogs)
  registerView("WindowsView", windowsView, hidden = windowsHidden)
  registerView("WindowsMultipleManagersView", multipleManagers, hidden = multipleHidden)
