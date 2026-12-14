## Copyright (c) 2026 Ghazali - MIT License (see LICENSE).
## Central engine runtime coordinating screen bounds, assets, styling, and main-loop scheduling.

import std/tables
import ./core/screen
import ./core/toolkit_bridge
import ./toolkit_assets
import ./call_later
import ./styles/composite_style_sheet
import ./backend/toolkit_options
import ./focus/focus_manager

type
  Toolkit* = ref object

var gStyleSheet: CompositeStyleSheet = nil
var gTheme: string = "default"
var gPixelsPerRem: int = 16

proc styleSheet*(): CompositeStyleSheet =
  ## single global stylesheet shared with components (core/toolkit_bridge)
  toolkit_bridge.toolkit().styleSheet

proc screen*(): Screen =
  screen.instance()

proc assets*(): ToolkitAssets =
  toolkit_assets.instance()

proc theme*(): string = gTheme
proc `theme=`*(val: string) = gTheme = val

proc pixelsPerRem*(): int = gPixelsPerRem
proc `pixelsPerRem=`*(val: int) = gPixelsPerRem = val

proc init*(options: ToolkitOptions = newToolkitOptions()) =
  screen().options = options
  screen().width = float(options.width)
  screen().height = float(options.height)

proc callLater*(fn: proc() {.closure.}) =
  call_later.callLater(fn)
