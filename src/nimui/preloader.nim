## Startup loading screen displaying asset preload progress and status feedback.

import std/strutils
import ./containers/box
import ./components/label
import ./core/screen
export box

type
  PreloadItem* = object
    `type`*: string
    resourceId*: string

  Preloader* = ref object of Box
    currentProgress*: int
    maxProgress*: int
    statusLabel*: Label

proc newPreloader*(): Preloader =
  result = Preloader(
    currentProgress: 0,
    maxProgress: 100
  )
  result.initComponent("Preloader", "Box")
  result.addTypeClasses("Preloader", "Box")
  result.id = "preloader"
  result.percentWidth = 100.0
  result.percentHeight = 100.0
  result.addClass("default-background")

  result.statusLabel = newLabel("Loading...")
  result.statusLabel.id = "preloader-label"
  result.statusLabel.horizontalAlign = "center"
  result.statusLabel.verticalAlign = "center"
  discard result.addComponent(result.statusLabel)

proc progress*(self: Preloader, current, maxVal: int) =
  self.currentProgress = current
  self.maxProgress = maxVal
  if not self.statusLabel.isNil:
    let percent = if maxVal > 0: int((float(current) / float(maxVal)) * 100.0) else: 0
    self.statusLabel.text = "Loading... " & $percent & "%"

proc increment*(self: Preloader) =
  self.progress(self.currentProgress + 1, self.maxProgress)

proc complete*(self: Preloader) =
  discard screen.instance().removeComponent(self)
