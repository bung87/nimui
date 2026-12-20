## Ports of NotificationsView, NotificationActionEventsView, MenusView, TooltipsView, SidebarsView,
## ScrollViewsEmptyContentsView.
import std/[random, strutils, options]
import ../../../src/nimui/core/screen
import ../../../src/nimui/containers/menus/menu
import ../../../src/nimui/containers/side_bar
import ../../../src/nimui/containers/box
import ../../../src/nimui/containers/scroll_view
import ../../../src/nimui/containers/list_view
import ../../../src/nimui/containers/tree_view
import ../../../src/nimui/containers/tree_view_node
import ../../../src/nimui/containers/table_view
import ../../../src/nimui/components/image
import ../../../src/nimui/components/check_box
import ../../../src/nimui/components/option_box
import ../../../src/nimui/data/data_source
import ../../../src/nimui/notifications/notification_manager
import ../../../src/nimui/notifications/notification_data
import ../../../src/nimui/notifications/notification_type
import ../../../src/nimui/events/notification_event
import ../../../src/nimui/tooltips/tooltip_manager
import ../../../src/nimui/tooltips/tooltip_options
import ../../../src/nimui/runtime_component_builder
import ../view_registry
import ./util

const lorem = "Lorem ipsum dolor sit amet, consectetur adipiscing elit. Curabitur laoreet egestas massa id posuere. Donec sit amet dolor pulvinar, euismod ante quis, semper tortor. "

proc note(title, body: string, kind = NotificationType.Default, expiryMs = 2000, actions: seq[NotificationActionData] = @[],
          icon = "", style = "") =
  discard notification_manager.instance().addNotification(NotificationData(
    title: title, body: body, `type`: kind, expiryMs: expiryMs, actions: actions, icon: icon, styleNames: style))

# ----------------------------------------------------------------------------------- NotificationsView
proc bindNote(root: Component, id: string, fn: proc()) =
  root.onClick(id, proc(e: MouseEvent) = fn())

proc notifications(root: Component) =
  bindNote(root, "basicNotificationButton", proc() = note("Basic Notification", "This is a the most basic notification, will will expire in 2 seconds"))
  bindNote(root, "nonExpiringNotificationButton", proc() = note("Non-Expiring Notification", "This notification will not expire, it must be manually dismissed by the user", expiryMs = -1))
  bindNote(root, "actionNotificationButton", proc() =
    note("Notification With Actions", "This notification has some actions attached to it, its also implied that it will not expire",
         expiryMs = -1, actions = @[NotificationActionData(text: "Foo"), NotificationActionData(text: "Bar")]))
  bindNote(root, "largeNotificationButton", proc() = note("Notification With Large Body", lorem.repeat(2), expiryMs = -1))
  bindNote(root, "hugeNotificationButton", proc() = note("Notification With Huge Body", lorem.repeat(8), expiryMs = -1))
  bindNote(root, "customIconNotificationButton", proc() =
    note("Notification With Custom Icon", "This notification has a custom icon, any icon can be used", icon = "haxeui-core/styles/default/haxeui_small.png"))
  bindNote(root, "defaultNotificationButton", proc() = note("Default Notification", "This notification has the default styling applied to it."))
  bindNote(root, "infoNotificationButton", proc() = note("Info Notification", "This notification has the info styling applied to it.", NotificationType.Info))
  bindNote(root, "errorNotificationButton", proc() = note("Error Notification", "This notification has the error styling applied to it.", NotificationType.Error))
  bindNote(root, "warningNotificationButton", proc() = note("Warning Notification", "This notification has the warning styling applied to it.", NotificationType.Warning))
  bindNote(root, "successNotificationButton", proc() = note("Success Notification", "This notification has the success styling applied to it.", NotificationType.Success))
  bindNote(root, "customNotificationButton", proc() = note("Custom Styled Notification", "This notification has has been styled by css", style = "custom-notification"))

var gActionListener: proc(e: NotificationEvent) {.closure.} = nil

proc notificationActionEvents(root: Component) =
  let evLabel = find(root, "actionNotificationEventLabel")
  let cbLabel = find(root, "actionNotificationCallbackLabel")
  let actions = @[NotificationActionData(text: "Foo"), NotificationActionData(text: "Bar")]
  root.onClick("actionNotificationEventButton", proc(e: MouseEvent) =
    evLabel.behaviours.set("text", v(""))
    note("Notification With Actions", "This notification has some actions attached to it, its also implied that it will not expire", expiryMs = -1, actions = actions))
  gActionListener = proc(e: NotificationEvent) =
    evLabel.behaviours.set("text", v("You chose " & e.actionData.text & "!"))
  notification_manager.instance().registerEvent(EventNotificationAction, gActionListener)
  root.onClick("actionNotificationCallbackButton", proc(e: MouseEvent) =
    cbLabel.behaviours.set("text", v(""))
    let cb = proc(a: NotificationActionData): bool =
      cbLabel.behaviours.set("text", v("You chose " & a.text & "!"))
      true
    note("Notification With Actions", "This notification has some actions attached to it, its also implied that it will not expire", expiryMs = -1,
         actions = @[NotificationActionData(text: "Foo", callback: cb), NotificationActionData(text: "Bar", callback: cb)]))

proc notificationActionEventsHidden(root: Component) =
  if not gActionListener.isNil:
    notification_manager.instance().unregisterEvent(EventNotificationAction, gActionListener)
    gActionListener = nil

# ------------------------------------------------------------------------------------------ MenusView
const myMenuXml = """<menu>
    <menu-item text="Item 1" />
    <menu-item text="Item 2" />
    <menu text="Item 3">
        <menu-item text="Sub Item 3A" />
        <menu-item text="Sub Item 3B" />
        <menu-item text="Sub Item 3C" />
    </menu>
    <menu-item text="Item 4" />
    <menu-item text="Item 5" />
</menu>"""
const cutCopyPasteXml = """<menu>
    <menu-item text="Cut" icon="icons/actions/cut.png" />
    <menu-item text="Copy" icon="icons/actions/copy.png" />
    <menu-item text="Paste" icon="icons/actions/paste.png" />
    <menu-separator />
    <menu-item text="Delete" icon="icons/actions/delete.png" />
</menu>"""

proc popup(xml: string, x, y: float) =
  let m = fromString(xml)
  m.left = x
  m.top = y
  discard screen.instance().addComponent(m)

proc menusView(root: Component) =
  let tree1 = TreeView(find(root, "tree1"))
  let r = tree1.addNode(obj({"text": v("root A"), "icon": v("haxeui-core/styles/default/haxeui_tiny.png")}))
  r.behaviours.set("expanded", toVariant(true))
  for (name, n) in [("child A-1", 3), ("child A-2", 2), ("child A-3", 4), ("child A-4", 0), ("child A-5", 0)]:
    let c = r.addNode(obj({"text": v(name), "icon": v("haxeui-core/styles/default/haxeui_tiny.png")}))
    if n > 0:
      c.behaviours.set("expanded", toVariant(true))
      for i in 1 .. n: discard c.addNode(obj({"text": v(name & "-" & $i), "icon": v("haxeui-core/styles/default/haxeui_tiny.png")}))
  find(root, "menuTarget1").registerEvent(EventRightMouseDown, proc(e: MouseEvent) = popup(myMenuXml, e.screenX, e.screenY))
  find(root, "menuTarget2").registerEvent(EventMouseDown, proc(e: MouseEvent) = popup(myMenuXml, e.screenX, e.screenY))
  for id in ["lv1", "tv1", "tree1"]:
    find(root, id).registerEvent(EventRightMouseDown, proc(e: MouseEvent) = popup(cutCopyPasteXml, e.screenX + 1, e.screenY + 1))

# -------------------------------------------------------------------------------------- TooltipsView
const customTipXml = """<item-renderer layout="horizontal" width="350">
    <image id="image" />
    <vbox width="100%">
        <label id="title" style="font-size: 20;text-decoration:underline" />
        <label id="content" width="100%" />
        <rule />
        <label id="footer" width="100%" style="font-style: italic" />
    </vbox>
</item-renderer>"""

proc tooltips(root: Component) =
  let images = ["error", "help", "info", "warning"]
  for i in 1 .. 9:
    let renderer = ItemRenderer(fromString(customTipXml))
    tooltip_manager.instance().addTooltip(find(root, "customTooltip" & $i), ToolTipOptions(
      renderer: renderer,
      tipData: obj({"image": v("haxeui-core/styles/shared/" & images[(i - 1) mod 4] & "-large.png"),
                    "title": v("Custom Tool Tip #" & $i), "footer": v("Footer #" & $i),
                    "content": v("This is the content for tooltip #" & $i & "\n\n" & lorem)})))

# --------------------------------------------------------------------------------------- SidebarsView
proc sidebars(root: Component) =
  root.onClick("showSideBar1", proc(e: MouseEvent) =
    let (xml, pos) =
      if CheckBox(find(root, "showSideBarLeft")).selected or OptionBox(find(root, "showSideBarLeft")).selected: ("1", "left")
      elif OptionBox(find(root, "showSideBarRight")).selected: ("1", "right")
      elif OptionBox(find(root, "showSideBarTop")).selected: ("2", "top")
      else: ("2", "bottom")
    let sb = newSideBar()
    if xml == "1":
      sb.width = 250.0
      sb.percentHeight = some(100.0)
    else:
      sb.percentWidth = some(100.0)
      sb.height = 250.0
    sb.position = pos
    if OptionBox(find(root, "sideBarShift")).selected: sb.`method` = "shift"
    elif OptionBox(find(root, "sideBarSquash")).selected: sb.`method` = "squash"
    elif OptionBox(find(root, "sideBarFloat")).selected: sb.`method` = "float"
    sb.modal = CheckBox(find(root, "sideBarModal")).selected
    sb.showSideBar())

# ---------------------------------------------------------------------- ScrollViewsEmptyContentsView
proc scrollEmpty(root: Component) =
  let contents = ["scrollview1Contents", "scrollview2Contents", "scrollview3Contents"]
  root.onClick("addItemsScrollViewButton", proc(e: MouseEvent) =
    for _ in 0 ..< 10:
      for id in contents:
        let img = newImage()
        img.behaviours.set("resource", v("haxeui-core/styles/default/haxeui.png"))
        discard find(root, id).addComponent(img))
  root.onClick("removeItemsScrollViewButton", proc(e: MouseEvent) =
    for id in contents: find(root, id).removeAllComponents())
  root.onClick("addItemsListViewButton", proc(e: MouseEvent) =
    for _ in 0 ..< 10:
      for id in ["listview1", "listview2", "listview3"]:
        discard find(root, id).dataSource.add(obj({"text": v("Item " & $rand(0xff))})))
  root.onClick("removeItemsListViewButton", proc(e: MouseEvent) =
    for id in ["listview1", "listview2", "listview3"]: find(root, id).dataSource.clear())

proc registerMiscViews*() =
  registerView("NotificationsView", notifications)
  registerView("NotificationActionEventsView", notificationActionEvents, hidden = notificationActionEventsHidden)
  registerView("MenusView", menusView)
  registerView("TooltipsView", tooltips)
  registerView("SidebarsView", sidebars)
  registerView("ScrollViewsEmptyContentsView", scrollEmpty)
