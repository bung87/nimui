## Route navigation coordinator: `{param}` path parameters, query strings, initial/error routes, view preservation
## and container handling. Port of haxe.ui.navigation.NavigationManager (browser history parts are JS-only and omitted).

import ../util/log
import std/[strutils, tables, options]
import ../core/component
export component
import ../core/interfaces
import ../core/screen
import ../events/navigation_event
import ../events/ui_event
import ../events/event_type
import ../util/event_map
import ../util/variant
import ../navigation/route_details

type
  NavigationManager* = ref object
    registeredRoutes: seq[RouteDetails]
    currentFullPath*: string
    lastPath: string
    defaultContainer*: Component              ## nil = the screen
    subDomain*: string
    preservedViews: Table[string, Component]
    events: EventMap

var gNavigationManagerInstance: NavigationManager = nil

proc instance*(): NavigationManager =
  if gNavigationManagerInstance.isNil:
    gNavigationManagerInstance = NavigationManager(
      registeredRoutes: @[], currentFullPath: "", defaultContainer: nil, subDomain: "",
      preservedViews: initTable[string, Component](), events: newEventMap())
  gNavigationManagerInstance

proc normalizePath(path: string): string =
  var p = path
  if p.startsWith("/"): p = p[1 .. ^1]
  if p.endsWith("/"): p = p[0 .. ^2]
  p = p.replace("//", "/")
  if not p.startsWith("/"): p = "/" & p
  p

proc registerEvent*(self: NavigationManager, t: EventType[NavigationEvent], listener: proc(e: NavigationEvent) {.closure.}, priority: int = 0) =
  discard self.events.add(t, listener, priority)
proc unregisterEvent*(self: NavigationManager, t: EventType[NavigationEvent], listener: proc(e: NavigationEvent) {.closure.}) =
  discard self.events.remove(t, listener)

proc registerRoute*(self: NavigationManager, path: string, route: RouteDetails) =
  var p = path
  if self.subDomain.len > 0 and not p.startsWith(self.subDomain) and not p.startsWith("/" & self.subDomain):
    p = self.subDomain & p
  let copy = route.clone()
  copy.path = normalizePath(p)
  self.registeredRoutes.add(copy)

proc currentPath*(self: NavigationManager): string {.inline.} = self.currentFullPath

proc isRouteMatch(path: string, candidate: RouteDetails): bool =
  if path == candidate.path: return true
  let pathParts = path.split('/')
  let candParts = candidate.path.split('/')
  if pathParts.len != candParts.len: return false
  for i in 0 ..< pathParts.len:
    let c = candParts[i]
    if c.startsWith("{") and c.endsWith("}"): continue
    if pathParts[i] != c: return false
  true

proc findRouteByPath(self: NavigationManager, path: string): RouteDetails =
  var route: RouteDetails = nil
  for r in self.registeredRoutes:
    if isRouteMatch(path, r):
      route = r; break
  if route.isNil: return nil
  result = route.clone()
  let names = result.path.split('/')
  let values = path.split('/')
  var params = initTable[string, Variant]()
  for i in 0 ..< names.len:
    let n = names[i]
    if n.startsWith("{") and n.endsWith("}"):
      params[n[1 ..< n.len - 1]] = toVariant(values[i])
  result.params = initTable[string, Variant]()
  for k, v in params: result.params[k] = v

proc findInitialRoute(self: NavigationManager): RouteDetails =
  for d in self.registeredRoutes:
    if d.initial: return d
  for d in self.registeredRoutes:
    if d.path.len == 0: return d

proc findErrorRoute(self: NavigationManager): RouteDetails =
  for d in self.registeredRoutes:
    if d.error: return d

proc applyPathParams(path: string, params: var Table[string, Variant]): string =
  ## `{key}` tokens are replaced by param values (and consumed); remaining simple values go to the query string
  result = path
  var consumed: seq[string]
  for k, v in params:
    let token = "{" & k & "}"
    if token in result:
      result = result.replace(token, v.toString())
      consumed.add k
  for k in consumed: params.del(k)
  consumed = @[]
  for k, v in params:
    if not v.isNull and (v.isNumber or v.isBool or v.isString):
      if "?" notin result: result.add "?"
      result.add k & "=" & v.toString() & "&"
      consumed.add k
  for k in consumed: params.del(k)
  if result.endsWith("&"): result = result[0 ..< result.len - 1]

proc getContainer(self: NavigationManager, r: RouteDetails): Component =
  if not r.containerComponent.isNil: return r.containerComponent
  self.defaultContainer          # nil means the screen

proc containerContains(container, view: Component): bool =
  if container.isNil:
    for c in screen.instance().rootComponents:
      if c == view: return true
    false
  else: view in container.childComponents

proc containerAdd(container, view: Component) =
  if container.isNil: discard screen.instance().addComponent(view)
  else: discard container.addComponent(view)

proc containerRemove(container, view: Component, dispose: bool) =
  if container.isNil: discard screen.instance().removeComponent(view, dispose)
  else: discard container.removeComponent(view, dispose)

proc navigateTo*(self: NavigationManager, path: string,
                 params: Table[string, Variant] = initTable[string, Variant](), replaceState: bool = false) =
  if self.registeredRoutes.len == 0: logWarn "WARNING: no routes registered"
  var callParams = params
  var p = applyPathParams(path, callParams)
  self.currentFullPath = p
  var pathParams = initTable[string, string]()
  if "?" in p:
    let q = p[p.find('?') + 1 .. ^1]
    p = p[0 ..< p.find('?')]
    for part in q.split('&'):
      let n = part.find('=')
      if n != -1: pathParams[part[0 ..< n]] = part[n + 1 .. ^1]
  if self.subDomain.len > 0 and not p.startsWith(self.subDomain) and not p.startsWith("/" & self.subDomain):
    p = self.subDomain & p
  p = normalizePath(p)
  var route = self.findRouteByPath(p)
  if route.isNil:
    let err = self.findErrorRoute()
    if err.isNil: return
    route = err.clone()
  var routeParams = route.params
  for k, v in pathParams: routeParams[k] = toVariant(v)
  for k, v in callParams: routeParams[k] = v
  let container = self.getContainer(route)
  var view: Component = nil
  proc make(): Component =
    if not route.viewFactory.isNil: route.viewFactory()
    elif not route.viewCtor.isNil: cast[Component](route.viewCtor())
    else: nil
  if route.preserveView:
    if self.preservedViews.hasKey(route.path): view = self.preservedViews[route.path]
    if view.isNil: view = make()
    if not view.isNil: self.preservedViews[route.path] = view
  else:
    view = make()
  if view.isNil: return
  # remove the views of every route that shares this container.
  # DEVIATION: Haxe updates route.component to the new view *before* this loop, so navigating to the same
  # route again (/user/1 -> /user/2) never removes the old view and it leaks into the container.
  for r in self.registeredRoutes:
    if r.hasContainer and r.containerComponent == container and not r.component.isNil and
       r.component != view and containerContains(container, r.component):
      containerRemove(container, r.component, not r.preserveView)
  # remember container/component on the registered route
  for r in self.registeredRoutes:
    if r.path == route.path:
      r.containerComponent = container
      r.hasContainer = true
      r.component = view
      break
  if not route.paramsApplier.isNil: route.paramsApplier(view, routeParams)
  elif not route.viewCtor.isNil: route.viewCtor().applyParams(routeParams)
  containerAdd(container, view)
  self.lastPath = p
  self.events.invoke(EventNavigationChanged, newNavigationEvent(EventNavigationChanged))

proc applyInitialRoute*(self: NavigationManager) =
  var path = ""
  var found = false
  if self.subDomain.len > 0 and path.startsWith(self.subDomain):
    path = normalizePath(path[self.subDomain.len .. ^1])
  let initial = self.findInitialRoute()
  if not initial.isNil:
    path = initial.path; found = true
  if found:
    if not path.startsWith("/"): path = "/" & path
    self.navigateTo(path)

proc `currentPath=`*(self: NavigationManager, value: string) = self.navigateTo(value)

proc reset*(self: NavigationManager) =
  ## test helper: forget all routes and preserved views
  self.registeredRoutes = @[]
  self.preservedViews.clear()
  self.currentFullPath = ""

proc setInstance*(m: NavigationManager) = gNavigationManagerInstance = m
