## Notification coordinator (faithful port of haxe.ui.notifications.NotificationManager):
## add/remove queues, SHOWN/HIDDEN events, expiry timers, stacking animation from the bottom-right.

import std/options
import ../core/screen
import ../core/component
export component
import ../containers/vbox
import ../notifications/notification_data
import ../events/notification_event
import ../events/ui_event
import ../events/event_type
import ../util/event_map
import ../animation/animation_builder
import ../animation/animation_sequence
import ../util/timer
import ../call_later
import ./notification
export notification

const
  DefaultExpiryMs = 3000
  GutterSize = 20.0
  Spacing = 10.0

type
  AnimationFn* = proc(notifications: seq[Notification]): seq[AnimationBuilder] {.closure.}

  NotificationManager* = ref object
    eventMap: EventMap
    currentNotifications: seq[Notification]
    maxNotifications*: int
    notificationDisplayDelayMs*: int
    animationFn*: AnimationFn
    isAnimating: bool
    addQueue, removeQueue: seq[Notification]
    timer: Timer

var gNotificationManagerInstance: NotificationManager = nil

proc registerEvent*(self: NotificationManager, `type`: EventType[NotificationEvent],
                    listener: proc(e: NotificationEvent) {.closure.}, priority: int = 0) =
  discard self.eventMap.add(`type`, listener, priority)

proc unregisterEvent*(self: NotificationManager, `type`: EventType[NotificationEvent],
                      listener: proc(e: NotificationEvent) {.closure.}) =
  discard self.eventMap.remove(`type`, listener)

proc dispatch*(self: NotificationManager, event: NotificationEvent, target: Notification = nil) =
  self.eventMap.invoke(EventType[NotificationEvent](event.`type`), event, ComponentRoot(target))

proc animateFromBottom*(notifications: seq[Notification]): seq[AnimationBuilder] =
  var baselineY = screen.instance().height - GutterSize
  for n in notifications:
    let b = newAnimationBuilder(n, duration = 0.2)
    discard b.setPosition(0.0, "top", float(int(n.top)), absolute = true)
    discard b.setPosition(100.0, "top", float(int(baselineY - n.height())), absolute = true)
    if n.opacity == 0.0:
      discard b.setPosition(0.0, "opacity", 0.0, absolute = true)
      discard b.setPosition(100.0, "opacity", 1.0, absolute = true)
    result.add b
    baselineY -= (n.height() + Spacing)

proc pushNotification(self: NotificationManager, n: Notification)
proc popNotification(self: NotificationManager, n: Notification)
proc removeNotification*(self: NotificationManager, n: Notification)

proc stopTimer(self: NotificationManager) =
  if self.timer.isNil: return
  self.timer.stop()
  self.timer = nil

proc onTimer(self: NotificationManager) =
  if self.isAnimating: return
  if self.addQueue.len > 0:
    let n = self.addQueue[0]; self.addQueue.delete(0)
    self.pushNotification(n)
  elif self.removeQueue.len > 0:
    let n = self.removeQueue[0]; self.removeQueue.delete(0)
    self.popNotification(n)
  if self.addQueue.len == 0 and self.removeQueue.len == 0: self.stopTimer()

proc startTimer(self: NotificationManager) =
  if not self.timer.isNil: return
  let selfRef = self
  self.timer = newTimer(100, proc() = selfRef.onTimer())

proc positionNotifications(self: NotificationManager) =
  if self.isAnimating: return
  self.isAnimating = true
  let sequence = newAnimationSequence()
  for builder in self.animationFn(self.currentNotifications): sequence.add(builder)
  let selfRef = self
  sequence.onComplete = proc() =
    selfRef.isAnimating = false
    if selfRef.removeQueue.len > 0:
      let n = selfRef.removeQueue[0]; selfRef.removeQueue.delete(0)
      selfRef.popNotification(n)
    elif selfRef.addQueue.len > 0:
      let n = selfRef.addQueue[0]; selfRef.addQueue.delete(0)
      selfRef.pushNotification(n)
  sequence.play()

proc dispatchEvent(self: NotificationManager, eventType: EventType[NotificationEvent], n: Notification) =
  let ev = newNotificationEvent(string(eventType))
  ev.notificationRef = ComponentRoot(n)
  n.dispatch(ev)
  self.dispatch(ev, n)

proc popNotification(self: NotificationManager, n: Notification) =
  if self.currentNotifications.find(n) == -1: return
  self.isAnimating = true
  let selfRef = self
  n.fadeOut(proc() =
    selfRef.dispatchEvent(EventNotificationHidden, n)
    selfRef.isAnimating = false
    let i = selfRef.currentNotifications.find(n)
    if i >= 0: selfRef.currentNotifications.delete(i)
    discard screen.instance().removeComponent(n)
    selfRef.positionNotifications())

proc pushNotification(self: NotificationManager, n: Notification) =
  if self.maxNotifications > 0:
    while self.currentNotifications.len > self.maxNotifications - 1:
      let old = self.currentNotifications.pop()
      old.fadeOut(proc() = discard screen.instance().removeComponent(old))
  n.opacity = 0.0
  discard screen.instance().addComponent(n)
  let selfRef = self
  callLater(proc() =
    if n.isDisposed: return
    n.validateNow()
    let scx = screen.instance().width
    let scy = screen.instance().height
    if n.height() > 300:
      n.height = 300
      n.contentContainer.percentHeight = 100
      n.bodyContainer.percentHeight = 100
    let baseline = scy - GutterSize
    n.left = scx - n.width() - GutterSize
    n.top = baseline - n.height()
    selfRef.dispatchEvent(EventNotificationShown, n)
    selfRef.currentNotifications.insert(n, 0)
    selfRef.positionNotifications())
  if n.notificationData.expiryMs > 0:
    discard delay(proc() =
      if n.isDisposed: return
      selfRef.removeNotification(n)
    , n.notificationData.expiryMs)

proc removeNotification*(self: NotificationManager, n: Notification) =
  if self.currentNotifications.find(n) == -1: return
  if self.isAnimating:
    self.removeQueue.add n
    self.startTimer()
    return
  self.popNotification(n)

proc clearNotifications*(self: NotificationManager) =
  for n in self.currentNotifications: self.removeNotification(n)

proc addNotification*(self: NotificationManager, data: NotificationData): Notification =
  var d = data
  if d.title.len == 0: d.title = "Notification"
  if d.actions.len == 0:
    if d.expiryMs == 0: d.expiryMs = DefaultExpiryMs
  elif d.expiryMs == 0:
    d.expiryMs = -1            # actions present: do not expire by default
  let n = newNotification()
  n.notificationData = d
  let selfRef = self
  n.registerEvent(EventDestroy, proc(e: UIEvent) =
    let i = selfRef.currentNotifications.find(n)
    if i >= 0: selfRef.currentNotifications.delete(i)
    if selfRef.currentNotifications.len == 0: selfRef.isAnimating = false)
  let show = proc() =
    if not selfRef.isAnimating: selfRef.pushNotification(n)
    else:
      selfRef.addQueue.add n
      selfRef.startTimer()
  if self.notificationDisplayDelayMs <= 0: show()
  else: discard delay(show, self.notificationDisplayDelayMs)
  n

proc instance*(): NotificationManager =
  if gNotificationManagerInstance.isNil:
    gNotificationManagerInstance = NotificationManager(maxNotifications: -1, notificationDisplayDelayMs: 50,
                                                      animationFn: animateFromBottom, eventMap: newEventMap())
    gRemoveNotificationHook = proc(n: Notification) = gNotificationManagerInstance.removeNotification(n)
    gNotificationManagerDispatch = proc(e: NotificationEvent, n: Notification) = gNotificationManagerInstance.dispatch(e, n)
  gNotificationManagerInstance
