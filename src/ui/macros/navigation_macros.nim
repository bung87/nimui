## Compile-time macros and templates generating route registrations and parameter bindings for navigatable views.

import std/macros
import ../navigation/route_details
import ../navigation/navigation_manager
import ../core/interfaces

macro registerRouteView*(path: static string, viewType: typedesc, isInitial: static bool = false,
                        isError: static bool = false, isPreserved: static bool = false): untyped =
  ## Registers a view component constructor against a navigation route path.
  let p = newStrLitNode(path)
  let initLit = newLit(isInitial)
  let errLit = newLit(isError)
  let prevLit = newLit(isPreserved)

  result = quote do:
    var details = newRouteDetails()
    details.path = `p`
    details.initial = `initLit`
    details.error = `errLit`
    details.preserveView = `prevLit`
    details.viewCtor = proc(): INavigatableView =
      let v = `viewType`()
      v.initComponent()
      cast[INavigatableView](v)
    navigation_manager.instance().registerRoute(`p`, details)

template navigatableRoute*(path: string, initial: bool = false, error: bool = false, preserve: bool = false) {.pragma.}
  ## Pragma marking a component view for route registration.
