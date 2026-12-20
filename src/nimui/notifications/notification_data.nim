## Descriptor for desktop notifications, toast banners, and alerts.

import ../util/variant
import ../notifications/notification_type

type
  NotificationActionData* = ref object
    text*: string
    icon*: Variant
    callback*: proc(action: NotificationActionData): bool {.closure.}

  NotificationData* = object
    body*: string
    title*: string
    icon*: string
    actions*: seq[NotificationActionData]
    expiryMs*: int
    `type`*: NotificationType
    styleNames*: string
