## Main application runner orchestrating startup sequences, preloading, and lifecycle events.

import std/options
import ./core/component
import ./core/screen
import ./toolkit
import ./toolkit_assets
import ./preloader
import ./backend/toolkit_options
import ./backend/app_impl
export app_impl

type
  App* = ref object of AppImpl
    preloaderComponent*: Preloader
    readyCalled*: bool

var gAppInstance*: App = nil

proc newApp*(options: ToolkitOptions = newToolkitOptions()): App =
  result = App(
    preloaderComponent: nil,
    readyCalled: false
  )
  result.initAppBase()
  result.options = options
  gAppInstance = result

proc ready*(self: App, onReady: proc() {.closure.}) =
  if self.readyCalled:
    onReady()
    return
  self.readyCalled = true

  self.init(proc() =
    toolkit.init(self.options)
    onReady()
  )

proc addComponent*(self: App, comp: Component): Component {.discardable.} =
  screen.instance().addComponent(comp)

proc run*(self: App) =
  self.start()
