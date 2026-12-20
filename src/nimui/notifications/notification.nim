## Toast and banner notification component displaying icon, body message, and action buttons.

import std/options
import ../core/component
export component
import ../containers/vbox
import ../containers/hbox
import ../containers/scroll_view
import ../components/label
import ../components/image
import ../components/button
import ../components/spacer
import ../components/horizontal_rule
import ../notifications/notification_data
import ../events/notification_event
import ../layouts/vertical_layout
import ../layouts/layout as layoutMod
import ../notifications/notification_type
import ../events/mouse_event
import ../events/ui_event
import ../events/event_type
import ../util/variant
export vbox

type
  Notification* = ref object of VBox
    titleLabel*: Label
    closeBtn*: Image
    iconImage*: Image
    bodyLabel*: Label
    actionsFooter*: HBox
    contentContainer*: HBox
    bodyContainer*: ScrollView
    actionsContainer*: HBox
    notificationDataVal*: NotificationData

proc newNotification*(): Notification

var gRemoveNotificationHook*: proc(n: Notification) {.closure.} = nil
var gNotificationManagerDispatch*: proc(e: NotificationEvent, n: Notification) {.closure.} = nil

proc notification*(e: NotificationEvent): Notification =
  if e.notificationRef.isNil: nil else: Notification(e.notificationRef)

proc closeNotification(self: Notification) =
  ## Haxe Notification.hide(): hiding goes through the manager (fade + restack)
  if not gRemoveNotificationHook.isNil: gRemoveNotificationHook(self)
  else: self.hide()

proc onActionButton(self: Notification, actionData: NotificationActionData) =
  var close = true
  if actionData.callback.isNil:
    let ev = newNotificationEvent("notificationaction")
    ev.notificationRef = ComponentRoot(self)
    ev.actionData = actionData
    self.dispatch(ev)
    if ev.canceled: close = false
    if not gNotificationManagerDispatch.isNil: gNotificationManagerDispatch(ev, self)
    if ev.canceled: close = false
  else:
    close = actionData.callback(actionData)
  if close: self.closeNotification()

proc makeActionHandler(self: Notification, actionData: NotificationActionData): proc(e: MouseEvent) =
  result = proc(e: MouseEvent) = self.onActionButton(actionData)

proc updateData(self: Notification) =
  let d = self.notificationDataVal
  self.titleLabel.text = d.title
  self.bodyLabel.text = d.body
  if d.icon.len > 0:
    self.iconImage.resource = toVariant(d.icon)
  else:
    case d.`type`
    of NotificationType.Info: self.addClass("info"); self.addClass("blue-notification")
    of NotificationType.Error: self.addClass("error"); self.addClass("red-notification")
    of NotificationType.Warning: self.addClass("warning"); self.addClass("yellow-notification")
    of NotificationType.Success: self.addClass("success"); self.addClass("green-notification")
    else: discard
  if d.styleNames.len > 0:
    self.styleNames = d.styleNames
    self.invalidateComponentStyle()
  if d.actions.len == 0:
    self.actionsFooter.hide()
  else:
    self.actionsContainer.removeAllComponents()
    for act in d.actions:
      let btn = newButton(act.text)
      if not act.icon.isNull: btn.behaviours.set("icon", act.icon)
      btn.registerEvent(EventClick, self.makeActionHandler(act))
      discard self.actionsContainer.addComponent(btn)
    self.actionsFooter.show()

proc newNotification*(): Notification =
  result = Notification()
  result.layoutFactory = proc(): Layout = newVerticalLayout()
  result.initComponent("Notification", "VBox", "Box")
  result.addTypeClasses("Notification", "VBox", "Box")
  result.addClass("notification")

  # Header
  let header = newHBox()
  header.percentWidth = 100.0

  result.titleLabel = newLabel("Notification")
  result.titleLabel.id = "title"
  result.titleLabel.percentWidth = 100.0
  discard header.addComponent(result.titleLabel)

  result.closeBtn = newImage()
  result.closeBtn.id = "closeButton"
  result.closeBtn.addClass("notification-close-button")
  discard header.addComponent(result.closeBtn)
  discard result.addComponent(header)

  let rule = newHorizontalRule()
  discard result.addComponent(rule)

  # Content
  let content = newHBox()
  content.id = "contentContainer"
  content.percentWidth = 100.0
  result.contentContainer = content

  result.iconImage = newImage()
  result.iconImage.id = "notificationIcon"
  discard content.addComponent(result.iconImage)

  let scroll = newScrollView()
  scroll.id = "bodyContainer"
  scroll.percentWidth = 100.0
  scroll.percentContentWidth = 100.0     # Haxe: contentWidth="100%"
  scroll.allowFocus = false
  result.bodyContainer = scroll
  let bodyBox = newVBox()                           # Haxe: <vbox width="100%"> around the body label
  bodyBox.percentWidth = 100.0
  result.bodyLabel = newLabel()
  result.bodyLabel.id = "body"
  result.bodyLabel.percentWidth = 100.0
  discard bodyBox.addComponent(result.bodyLabel)
  discard scroll.addComponent(bodyBox)
  discard content.addComponent(scroll)
  discard result.addComponent(content)

  # Footer
  result.actionsFooter = newHBox()
  result.actionsFooter.percentWidth = 100.0
  result.actionsFooter.hidden = true

  let sp = newSpacer()
  sp.percentWidth = 100.0
  discard result.actionsFooter.addComponent(sp)

  result.actionsContainer = newHBox()
  discard result.actionsFooter.addComponent(result.actionsContainer)
  discard result.addComponent(result.actionsFooter)

  let selfRef = result
  selfRef.closeBtn.registerEvent(EventClick, proc(e: MouseEvent) = selfRef.closeNotification())

proc notificationData*(self: Notification): NotificationData {.inline.} =
  self.notificationDataVal

proc `notificationData=`*(self: Notification, data: NotificationData) =
  self.notificationDataVal = data
  self.updateData()
