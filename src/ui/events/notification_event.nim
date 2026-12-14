## Toast, dialog, and badge notification interaction events.

import ./ui_event
import ./event_type
import ../notifications/notification_data
import ../util/variant
export ui_event
export notification_data

type
  NotificationEvent* = ref object of UIEvent
    notificationRef*: ComponentRoot          ## the Notification component (typed accessor in notifications/notification)
    actionData*: NotificationActionData

proc newNotificationEvent*(eventType: string): NotificationEvent =
  NotificationEvent(`type`: eventType)

method clone*(self: NotificationEvent): UIEvent =
  let c = newNotificationEvent(self.`type`)
  c.notificationRef = self.notificationRef
  c.actionData = self.actionData
  c.targetRef = self.targetRef
  c

let
  EventNotificationShown*  = eventType[NotificationEvent]("notificationshown")
  EventNotificationHidden* = eventType[NotificationEvent]("notificationhidden")
  EventNotificationAction* = eventType[NotificationEvent]("notificationaction")
