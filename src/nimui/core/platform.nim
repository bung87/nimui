## Global platform query accessors and standard dimensions.

import ../backend/platform_base
export platform_base

const
  MetricVScrollWidth* = "platform.metrics.vscroll.width"
  MetricHScrollHeight* = "platform.metrics.hscroll.height"

type
  Platform* = ref object of PlatformBase

var gPlatformInstance: Platform = nil

proc instance*(): Platform =
  if gPlatformInstance.isNil:
    gPlatformInstance = Platform()
  gPlatformInstance

proc vscrollWidth*(): float =
  instance().getMetric(MetricVScrollWidth)

proc hscrollHeight*(): float =
  instance().getMetric(MetricHScrollHeight)
