## Copyright (c) 2026 Ghazali - MIT License (see LICENSE).
## HaxeUI component explorer, ported to nimui. One source, two targets:
##   native:  nim c  -d:release examples/explorer/explorer.nim
##   browser: nim js -d:release examples/explorer/explorer.nim   (see tools/explorer/build_web.sh)
import std/tables
import ../../src/ui/backend/embed_images
import ./view_table
import std/os
import ../../src/ui/core/screen
import ../../src/ui/runtime_component_builder
import ../../src/ui/toolkit
import ../../src/ui/styles/composite_style_sheet
import ../../src/ui/backend/toolkit_init
import ../../src/ui/backend/app_impl
import ../../src/ui/backend/embedded_assets
import ../../src/ui/tooltips/tooltip_manager
import ./data
import ./shell
import ./custom
import ./views/data_views
import ./views/data_views2
import ./views/window_views
import ./views/misc_views
import ./views/graphics_views
import ./views/file_dialog_views
import ./views/canvas_icon_views
import ./views/more_views
when not defined(js):
  import std/[strutils, os]
  import pixie
  import ../../src/ui/util/timer
  import ../../src/ui/core/component
  import ../../src/ui/events/mouse_event
import ../../src/ui/themes/theme_manager

const imageSizes = imageSizesIn(currentSourcePath().parentDir / "assets")        # sizes of the explorer's images/icons (needed synchronously by the DOM backend)

proc registerThemeCss() =
  ## module.xml <themes><default/><dark/>: the explorer's own css per theme (re-applied on theme changes)
  let tm = theme_manager.instance()
  for name in ["default", "dark"]:
    let css = resourceText("themes/" & name & "/main.css")
    if css.len > 0: tm.addStyleResource(name, "explorer/themes/" & name & "/main.css", 0.0, css)

when not defined(js):
  proc once(delayMs: int, fn: proc() {.closure.}) =
    var t: Timer = nil
    t = newTimer(delayMs, proc() =
      t.stop()
      fn())

when not defined(js):
  proc scheduleClick(s: Shell, cid: string, delayMs: int) =
    once(delayMs, proc() =
      let target = findComponent[Component](s.currentView(), cid, recursive = true)
      if target.isNil: stderr.writeLine "click hook: no component with id " & cid
      else: target.dispatch(newMouseEvent(EventClick)))

let app = newAppImpl()
app.options.title = "HaxeUI Component Explorer (nimui)"
when not defined(js):
  app.options.width = 1100
  app.options.height = 720
  addAssetRoot(getAppDir() / "assets")                              # a shipped build keeps its assets next to the binary
  addAssetRoot(currentSourcePath().parentDir / "assets")           # running from the source tree
else:
  app.options.backendOptions["fillWindow"] = toVariant(true)   # use the whole browser window
registerImageSizes(imageSizes)
when defined(js):
  # the tree/tab icons are tiny: ship them inside the bundle instead of ~70 requests at startup
  registerInlineImages(embedImages(currentSourcePath().parentDir / "assets" / "icons" / "svg", @["svg"], "icons/svg/"))
app.init(proc() =
  discard tooltip_manager.instance()
  registerCustomComponents()
  registerDataViews()
  registerDataViews2()
  registerWindowViews()
  registerMiscViews()
  registerFileDialogViews()
  registerCanvasIconViews()
  registerGraphicsViews()
  registerMoreViews()
  registerThemeCss()
  theme_manager.instance().applyTheme(toolkit.theme())
  let selectFirst = when defined(js): true else: getEnv("EXPLORER_VIEW").len == 0
  let s = buildShell(selectFirst)
  discard screen.instance().addComponent(s.root)
  when defined(js):
    # browser test hooks (tools/explorer/web_scan.js): explorerShow(i), explorerClick(id), explorerTheme(name), explorerViewCount
    proc exportFn1(name: cstring, fn: proc(i: int) {.closure.}) {.importjs: "window[#] = #".}
    proc exportFn2(name: cstring, fn: proc(i: cstring) {.closure.}) {.importjs: "window[#] = #".}
    proc exportNum(name: cstring, v: int) {.importjs: "window[#] = #".}
    exportFn1("explorerShow", proc(i: int) = s.showViewByIndex(i))
    exportFn2("explorerClick", proc(id: cstring) =
      let target = findComponent[Component](s.currentView(), $id, recursive = true)
      if not target.isNil: target.dispatch(newMouseEvent(EventClick)))
    exportFn2("explorerTheme", proc(name: cstring) = changeTheme($name))
    exportNum("explorerViewCount", viewList.len)
  when not defined(js):
    if getEnv("EXPLORER_THEME").len > 0: changeTheme(getEnv("EXPLORER_THEME"))
    # test hooks: EXPLORER_VIEW=<index> shows that view; EXPLORER_CLICK=id,id clicks components of it;
    # EXPLORER_SHOT=<png> saves a screenshot and exits. Steps are chained, each relative to the previous one.
    let viewEnv = getEnv("EXPLORER_VIEW")
    let clickEnv = getEnv("EXPLORER_CLICK")
    let shotPath = getEnv("EXPLORER_SHOT")
    if viewEnv.len > 0:
      let idx = parseInt(viewEnv)
      once(300, proc() =
        try: s.showViewByIndex(idx)
        except CatchableError as e: stderr.writeLine "showView failed: " & e.msg
        var delay = 700
        if clickEnv.len > 0:
          for id in clickEnv.split(','):
            scheduleClick(s, id.strip(), delay)      # a helper: closures made inside a loop body share the loop variable
            delay += 500
        if shotPath.len > 0:
          once(delay + 1200, proc() =
            app.screenImage.writeFile(shotPath)
            app.exit())))
app.start()
