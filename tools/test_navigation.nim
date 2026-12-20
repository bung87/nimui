## NavigationManager: routes, path/query params, error + initial route, view preservation, containers, events
import std/[options, strutils, tables]
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/core/interfaces
import ../src/nimui/containers/box
import ../src/nimui/navigation/navigation_manager as nav
import ../src/nimui/navigation/route_details
import ../src/nimui/events/navigation_event
import ../src/nimui/util/variant
import ../src/nimui/runtime_component_builder
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/screen_impl
var failures = 0
proc check(n: string, ok: bool, info = "") =
  if not ok: inc failures; echo "FAIL  ", n, "  ", info
  else: echo "ok    ", n
applyCurrentTheme()
let scr = screen.instance()
scr.width = 400; scr.height = 300
let host = newBox()
host.id = "host"
let host2 = newBox()
host2.id = "host2"
discard scr.addComponent(host)
discard scr.addComponent(host2)

var lastParams = initTable[string, Variant]()
var created = 0
proc route(path, name: string, initial = false, error = false, preserve = false, container: Component = nil): RouteDetails =
  let r = newRouteDetails()
  r.initial = initial; r.error = error; r.preserveView = preserve
  r.viewFactory = proc(): Component =
    inc created
    let b = newBox()
    b.id = name
    Component(b)
  r.paramsApplier = proc(v: Component, params: Table[string, Variant]) =
    lastParams = params
  r.containerComponent = container
  r

proc has(c: Component, id: string): bool = not findComponent[Component](c, id, false).isNil
proc kids(c: Component): int = c.childComponents.len

let nm = nav.instance()
nm.defaultContainer = host
nm.registerRoute("/", route("/", "home", initial = true))
nm.registerRoute("/user/{id}", route("/user/{id}", "user"))
nm.registerRoute("/files/{dir}/{name}", route("/files/{dir}/{name}", "file"))
nm.registerRoute("/cached", route("/cached", "cached", preserve = true))
nm.registerRoute("/side", route("/side", "side", container = host2))
var changes = 0
let listener = proc(e: NavigationEvent) = inc changes
nm.registerEvent(EventNavigationChanged, listener)

nm.applyInitialRoute()
check "initial route is shown in the default container", host.has("home") and host.kids == 1, $host.kids
check "NAVIGATION_CHANGED fired", changes == 1, $changes

nm.navigateTo("/user/42")
check "path param route replaces the previous view", host.has("user") and not host.has("home") and host.kids == 1
check "path param extracted", lastParams.hasKey("id") and lastParams["id"].toString() == "42", $lastParams.len
check "currentPath", nm.currentPath == "/user/42", nm.currentPath
nm.navigateTo("/files/docs/readme")
check "two path params", lastParams["dir"].toString() == "docs" and lastParams["name"].toString() == "readme"
nm.navigateTo("/user/7?tab=info&x=1")
check "query string params", lastParams["id"].toString() == "7" and lastParams["tab"].toString() == "info" and lastParams["x"].toString() == "1"
check "currentPath keeps the query", nm.currentPath == "/user/7?tab=info&x=1", nm.currentPath

var pm = initTable[string, Variant]()
pm["id"] = toVariant(9)
pm["flag"] = toVariant(true)
nm.navigateTo("/user/{id}", pm)
check "params map fills {tokens}", nm.currentPath.startsWith("/user/9"), nm.currentPath
check "left-over simple params become the query", "flag=true" in nm.currentPath, nm.currentPath
check "params reach the view", lastParams["id"].toString() == "9" and lastParams["flag"].toString() == "true"

let before = changes
nm.navigateTo("/nowhere")
check "unknown path with no error route does nothing", host.has("user") and changes == before
nm.registerRoute("/error", route("/error", "oops", error = true))
nm.navigateTo("/nowhere")
check "unknown path uses the error route", host.has("oops") and not host.has("user")

# --- preserveView
nm.navigateTo("/cached")
let c1 = findComponent[Component](host, "cached", false)
nm.navigateTo("/user/1")
check "preserved view is detached, not shown", not host.has("cached")
nm.navigateTo("/cached")
let c2 = findComponent[Component](host, "cached", false)
check "preserved view comes back as the same instance", c1 == c2 and not c1.isNil
let createdBefore = created
nm.navigateTo("/user/2")
nm.navigateTo("/user/3")
check "non-preserved routes build a new view each time", created == createdBefore + 2, $(created - createdBefore)
check "re-navigating the same route does not leak old views", host.kids == 1, $host.kids

# --- separate containers
nm.navigateTo("/side")
check "route container is respected", host2.has("side") and not host.has("side")
check "the other container keeps its view", host.has("user"), $host.kids
nm.navigateTo("/user/4")
check "navigating elsewhere leaves host2's view", host2.has("side") and host.has("user")

# --- setter + subdomain
nm.currentPath = "/user/5"
check "currentPath= navigates", host.has("user") and lastParams["id"].toString() == "5"
nm.reset()
nm.subDomain = "app"
nm.registerRoute("/user/{id}", route("/user/{id}", "user"))
nm.navigateTo("/user/6")
check "subDomain prefix is applied for registration and lookup", host.has("user") and lastParams["id"].toString() == "6"
nm.unregisterEvent(EventNavigationChanged, listener)
let c = changes
nm.navigateTo("/user/7")
check "unregistered listener not called", changes == c
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
