## Extensible handler intercepting custom CSS directive application on components.

import std/tables
import ../core/component_base
import ./elements/directive

type
  DirectiveHandler* = ref object of RootObj

method apply*(self: DirectiveHandler, component: Component, directive: Directive) {.base.} =
  discard

type
  DirectiveHandlerFactory* = proc(): DirectiveHandler {.closure.}

var gDirectiveHandlers = initTable[string, DirectiveHandlerFactory]()
var gDirectiveHandlerInstances = initTable[string, DirectiveHandler]()

proc registerDirectiveHandler*(name: string, factory: DirectiveHandlerFactory) =
  gDirectiveHandlers[name] = factory

proc hasDirectiveHandler*(name: string): bool =
  gDirectiveHandlers.hasKey(name)

proc getDirectiveHandler*(name: string): DirectiveHandler =
  if gDirectiveHandlerInstances.hasKey(name):
    return gDirectiveHandlerInstances[name]
  if gDirectiveHandlers.hasKey(name):
    let instance = gDirectiveHandlers[name]()
    gDirectiveHandlerInstances[name] = instance
    return instance
  nil
