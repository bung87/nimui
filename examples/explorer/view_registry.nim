## Code-behind registry: the Nim counterpart of the explorer's view classes. A view class (keyed by its Haxe
## class name) may attach behaviour to the freshly loaded XML tree and react to being shown / hidden.
import std/tables
import ../../src/nimui/core/component

type
  ViewBehaviour* = object
    setup*: proc(root: Component) {.closure.}      ## after the XML is built (Haxe: constructor + onReady)
    shown*: proc(root: Component) {.closure.}
    hidden*: proc(root: Component) {.closure.}

var gBehaviours: Table[string, ViewBehaviour]

proc registerView*(viewClass: string, setup: proc(root: Component) {.closure.},
                   shown: proc(root: Component) {.closure.} = nil,
                   hidden: proc(root: Component) {.closure.} = nil) =
  gBehaviours[viewClass] = ViewBehaviour(setup: setup, shown: shown, hidden: hidden)

proc behaviourOf*(viewClass: string): ViewBehaviour =
  gBehaviours.getOrDefault(viewClass)
