## Classification types for user feedback, toast banners, and dialog messages.

type
  NotificationType* {.pure.} = enum
    Default
    Info
    Warning
    Error
    Success
