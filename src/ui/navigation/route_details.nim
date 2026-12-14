## View navigation route mapping and view factory binding.

import std/tables
import ../core/component_base
import ../core/interfaces
import ../util/variant

type
  INavigatableView* = ref object of RootObj

  RouteDetails* = ref object
    viewCtor*: proc(): INavigatableView {.closure.}
    viewFactory*: proc(): Component {.closure.}                        ## Nim-idiomatic alternative to viewCtor
    paramsApplier*: proc(view: Component, params: Table[string, Variant]) {.closure.}
    path*: string
    initial*: bool
    error*: bool
    preserveView*: bool
    containerId*: string
    container*: IComponentContainer                                   ## legacy, unused (Component is not an IComponentContainer in Nim)
    containerComponent*: Component                                    ## where the view goes (nil = screen)
    component*: Component
    hasContainer*: bool                                              ## set once a container was resolved for this route
    params*: Table[string, Variant]

method applyParams*(self: INavigatableView, params: Table[string, Variant]) {.base.} =
  discard

proc newRouteDetails*(): RouteDetails =
  RouteDetails(
    params: initTable[string, Variant]()
  )

proc clone*(self: RouteDetails): RouteDetails =
  result = newRouteDetails()
  result.viewCtor = self.viewCtor
  result.viewFactory = self.viewFactory
  result.paramsApplier = self.paramsApplier
  result.path = self.path
  result.initial = self.initial
  result.error = self.error
  result.preserveView = self.preserveView
  result.containerId = self.containerId
  result.container = self.container
  result.containerComponent = self.containerComponent
  result.component = self.component
  result.hasContainer = self.hasContainer
  for k, v in self.params:
    result.params[k] = v
