## Complete visual style definition backing every interactive component.

import std/[options, tables, strutils]
import ../util/variant
import ../filters/filter
import ../filters/drop_shadow
import ../filters/filter_parser
import ./value
import ./value_tools
import ./easing_function
import ./elements/directive

type
  StyleBorderType* {.pure.} = enum
    None
    Full
    Compound

  FontWeight* = distinct int

const
  FontWeightThin*       = FontWeight(100)
  FontWeightExtraLight* = FontWeight(200)
  FontWeightLight*      = FontWeight(300)
  FontWeightRegular*    = FontWeight(400)
  FontWeightMedium*     = FontWeight(500)
  FontWeightSemiBold*   = FontWeight(600)
  FontWeightBold*       = FontWeight(700)
  FontWeightExtraBold*  = FontWeight(800)
  FontWeightBlack*      = FontWeight(900)

proc `==`*(a, b: FontWeight): bool {.borrow.}

type
  AnimationOptions* = ref object
    duration*: float
    delay*: float
    iterationCount*: int
    easingFunction*: EasingFunction
    direction*: string
    fillMode*: string

proc newAnimationOptions*(): AnimationOptions =
  AnimationOptions(
    duration: 0.0,
    delay: 0.0,
    iterationCount: 1,
    easingFunction: EasingFunction.Ease,      # Haxe Animation defaults (options only override when set in CSS)
    direction: "normal",
    fillMode: "forwards"
  )

proc compareTo*(a, b: AnimationOptions): bool =
  if a.isNil and b.isNil: return true
  if a.isNil or b.isNil: return false
  a.duration == b.duration and a.delay == b.delay and
    a.iterationCount == b.iterationCount and
    a.easingFunction == b.easingFunction and
    a.direction == b.direction and a.fillMode == b.fillMode

type
  Style* = ref object
    # Layout & Positioning
    left*, top*: Option[float]
    autoWidth*, autoHeight*: Option[bool]
    width*, height*: Option[float]
    percentWidth*, percentHeight*: Option[float]
    minWidth*, minHeight*: Option[float]
    maxWidth*, maxHeight*: Option[float]
    minPercentWidth*, minPercentHeight*: Option[float]
    maxPercentWidth*, maxPercentHeight*: Option[float]
    initialWidth*, initialHeight*: Option[float]
    initialPercentWidth*, initialPercentHeight*: Option[float]

    # Box Model
    paddingTop*, paddingLeft*, paddingRight*, paddingBottom*: Option[float]
    marginTop*, marginLeft*, marginRight*, marginBottom*: Option[float]
    horizontalSpacing*, verticalSpacing*: Option[float]

    # Colors & Backgrounds
    color*: Option[int]
    backgroundColor*, backgroundColorEnd*: Option[int]
    backgroundOpacity*: Option[float]
    backgroundGradientStyle*: Option[string]
    backgroundImage*: Variant
    backgroundImageRepeat*: Option[string]
    backgroundPositionX*, backgroundPositionY*: Option[float]
    backgroundImageClipTop*, backgroundImageClipLeft*, backgroundImageClipBottom*, backgroundImageClipRight*: Option[float]
    backgroundImageSliceTop*, backgroundImageSliceLeft*, backgroundImageSliceBottom*, backgroundImageSliceRight*: Option[float]
    backgroundWidth*, backgroundHeight*: Option[float]
    backgroundWidthPercent*, backgroundHeightPercent*: Option[float]

    # Borders
    borderColor*, borderTopColor*, borderLeftColor*, borderBottomColor*, borderRightColor*: Option[int]
    borderSize*, borderTopSize*, borderLeftSize*, borderBottomSize*, borderRightSize*: Option[float]
    borderRadius*, borderRadiusTopLeft*, borderRadiusTopRight*, borderRadiusBottomLeft*, borderRadiusBottomRight*: Option[float]
    borderOpacity*: Option[float]
    borderStyle*: Option[string]

    # Icon & Alignment
    icon*: Variant
    iconPosition*: Option[string]
    horizontalAlign*, verticalAlign*, textAlign*: Option[string]

    # Typography
    fontName*: Option[string]
    fontSize*: Option[float]
    fontBold*, fontItalic*, fontUnderline*, fontStrikeThrough*: Option[bool]
    fontWeight*: Option[FontWeight]

    # Filters & Effects
    opacity*: Option[float]
    clip*, native*, hidden*: Option[bool]
    cursor*: Option[string]
    cursorOffsetX*, cursorOffsetY*: Option[int]
    filter*, backdropFilter*: seq[Filter]

    # Animation
    animationName*: Option[string]
    animationOptions*: AnimationOptions

    # Layout Behaviors
    layout*: Option[string]
    includeInLayout*: Option[bool]
    justifyContent*: Option[string]
    wordWrap*: Option[bool]
    imageRendering*: Option[string]
    mode*, pointerEvents*, contentType*, direction*, scaleMode*, resource*: Option[string]
    contentWidth*, contentHeight*: Option[float]
    contentWidthPercent*, contentHeightPercent*: Option[float]

    layoutProperties*: Table[string, Variant]
    customDirectives*: Table[string, Directive]

proc newStyle*(): Style =
  Style(
    filter: @[],
    backdropFilter: @[],
    icon: newVariant(),
    backgroundImage: newVariant(),
    layoutProperties: default(Table[string, Variant]),   # allocate on first use
    customDirectives: default(Table[string, Directive])
  )

proc borderType*(self: Style): StyleBorderType =
  let hasLeft = self.borderLeftSize.isSome and self.borderLeftSize.get() > 0.0
  let hasRight = self.borderRightSize.isSome and self.borderRightSize.get() > 0.0
  let hasTop = self.borderTopSize.isSome and self.borderTopSize.get() > 0.0
  let hasBottom = self.borderBottomSize.isSome and self.borderBottomSize.get() > 0.0
  let colorsEqual = self.borderLeftColor == self.borderRightColor and
                    self.borderLeftColor == self.borderTopColor and
                    self.borderLeftColor == self.borderBottomColor
  if not hasLeft and not hasRight and not hasTop and not hasBottom:
    StyleBorderType.None
  elif hasLeft and hasRight and hasTop and hasBottom and colorsEqual:
    StyleBorderType.Full
  else:
    StyleBorderType.Compound

proc hasBorder*(self: Style): bool {.inline.} =
  self.borderType() != StyleBorderType.None

template assignIfSome[T](dst, src: Option[T]) =
  if src.isSome: dst = src

proc apply*(self: Style, s: Style) =
  if s.isNil: return
  assignIfSome(self.left, s.left)
  assignIfSome(self.top, s.top)
  assignIfSome(self.width, s.width)
  assignIfSome(self.height, s.height)
  assignIfSome(self.autoWidth, s.autoWidth)
  assignIfSome(self.autoHeight, s.autoHeight)
  assignIfSome(self.percentWidth, s.percentWidth)
  assignIfSome(self.percentHeight, s.percentHeight)
  assignIfSome(self.minWidth, s.minWidth)
  assignIfSome(self.minHeight, s.minHeight)
  assignIfSome(self.maxWidth, s.maxWidth)
  assignIfSome(self.maxHeight, s.maxHeight)

  assignIfSome(self.paddingTop, s.paddingTop)
  assignIfSome(self.paddingLeft, s.paddingLeft)
  assignIfSome(self.paddingRight, s.paddingRight)
  assignIfSome(self.paddingBottom, s.paddingBottom)

  assignIfSome(self.marginTop, s.marginTop)
  assignIfSome(self.marginLeft, s.marginLeft)
  assignIfSome(self.marginRight, s.marginRight)
  assignIfSome(self.marginBottom, s.marginBottom)

  assignIfSome(self.horizontalSpacing, s.horizontalSpacing)
  assignIfSome(self.verticalSpacing, s.verticalSpacing)
  assignIfSome(self.color, s.color)
  assignIfSome(self.backgroundColor, s.backgroundColor)
  assignIfSome(self.backgroundColorEnd, s.backgroundColorEnd)
  assignIfSome(self.backgroundOpacity, s.backgroundOpacity)
  assignIfSome(self.backgroundGradientStyle, s.backgroundGradientStyle)

  if not s.backgroundImage.isNull: self.backgroundImage = s.backgroundImage
  assignIfSome(self.backgroundImageRepeat, s.backgroundImageRepeat)

  assignIfSome(self.borderColor, s.borderColor)
  assignIfSome(self.borderTopColor, s.borderTopColor)
  assignIfSome(self.borderLeftColor, s.borderLeftColor)
  assignIfSome(self.borderRightColor, s.borderRightColor)
  assignIfSome(self.borderBottomColor, s.borderBottomColor)

  assignIfSome(self.borderSize, s.borderSize)
  assignIfSome(self.borderTopSize, s.borderTopSize)
  assignIfSome(self.borderLeftSize, s.borderLeftSize)
  assignIfSome(self.borderRightSize, s.borderRightSize)
  assignIfSome(self.borderBottomSize, s.borderBottomSize)

  assignIfSome(self.borderRadius, s.borderRadius)
  assignIfSome(self.borderRadiusTopLeft, s.borderRadiusTopLeft)
  assignIfSome(self.borderRadiusTopRight, s.borderRadiusTopRight)
  assignIfSome(self.borderRadiusBottomLeft, s.borderRadiusBottomLeft)
  assignIfSome(self.borderRadiusBottomRight, s.borderRadiusBottomRight)

  assignIfSome(self.horizontalAlign, s.horizontalAlign)
  assignIfSome(self.verticalAlign, s.verticalAlign)
  assignIfSome(self.textAlign, s.textAlign)
  assignIfSome(self.opacity, s.opacity)
  assignIfSome(self.clip, s.clip)
  assignIfSome(self.hidden, s.hidden)

  assignIfSome(self.fontName, s.fontName)
  assignIfSome(self.fontSize, s.fontSize)
  assignIfSome(self.fontBold, s.fontBold)
  assignIfSome(self.fontItalic, s.fontItalic)
  assignIfSome(self.fontUnderline, s.fontUnderline)

  assignIfSome(self.layout, s.layout)
  assignIfSome(self.includeInLayout, s.includeInLayout)
  assignIfSome(self.mode, s.mode)
  assignIfSome(self.pointerEvents, s.pointerEvents)
  assignIfSome(self.contentType, s.contentType)
  assignIfSome(self.direction, s.direction)
  assignIfSome(self.scaleMode, s.scaleMode)
  assignIfSome(self.resource, s.resource)


  # --- remaining Haxe Style.apply merges ---
  assignIfSome(self.minPercentWidth, s.minPercentWidth)
  assignIfSome(self.minPercentHeight, s.minPercentHeight)
  assignIfSome(self.maxPercentWidth, s.maxPercentWidth)
  assignIfSome(self.maxPercentHeight, s.maxPercentHeight)
  assignIfSome(self.initialWidth, s.initialWidth)
  assignIfSome(self.initialHeight, s.initialHeight)
  assignIfSome(self.initialPercentWidth, s.initialPercentWidth)
  assignIfSome(self.initialPercentHeight, s.initialPercentHeight)
  assignIfSome(self.backgroundPositionX, s.backgroundPositionX)
  assignIfSome(self.backgroundPositionY, s.backgroundPositionY)
  assignIfSome(self.backgroundImageClipTop, s.backgroundImageClipTop)
  assignIfSome(self.backgroundImageClipLeft, s.backgroundImageClipLeft)
  assignIfSome(self.backgroundImageClipBottom, s.backgroundImageClipBottom)
  assignIfSome(self.backgroundImageClipRight, s.backgroundImageClipRight)
  assignIfSome(self.backgroundImageSliceTop, s.backgroundImageSliceTop)
  assignIfSome(self.backgroundImageSliceLeft, s.backgroundImageSliceLeft)
  assignIfSome(self.backgroundImageSliceBottom, s.backgroundImageSliceBottom)
  assignIfSome(self.backgroundImageSliceRight, s.backgroundImageSliceRight)
  assignIfSome(self.backgroundWidth, s.backgroundWidth)
  assignIfSome(self.backgroundHeight, s.backgroundHeight)
  assignIfSome(self.backgroundWidthPercent, s.backgroundWidthPercent)
  assignIfSome(self.backgroundHeightPercent, s.backgroundHeightPercent)
  assignIfSome(self.borderOpacity, s.borderOpacity)
  assignIfSome(self.borderStyle, s.borderStyle)
  if not s.icon.isNull: self.icon = s.icon
  assignIfSome(self.iconPosition, s.iconPosition)
  assignIfSome(self.fontStrikeThrough, s.fontStrikeThrough)
  assignIfSome(self.fontWeight, s.fontWeight)
  assignIfSome(self.native, s.native)
  assignIfSome(self.cursor, s.cursor)
  assignIfSome(self.cursorOffsetX, s.cursorOffsetX)
  assignIfSome(self.cursorOffsetY, s.cursorOffsetY)
  if s.filter.len > 0: self.filter = s.filter
  if s.backdropFilter.len > 0: self.backdropFilter = s.backdropFilter
  assignIfSome(self.animationName, s.animationName)
  assignIfSome(self.justifyContent, s.justifyContent)
  assignIfSome(self.wordWrap, s.wordWrap)
  assignIfSome(self.imageRendering, s.imageRendering)
  assignIfSome(self.contentWidth, s.contentWidth)
  assignIfSome(self.contentHeight, s.contentHeight)
  assignIfSome(self.contentWidthPercent, s.contentWidthPercent)
  assignIfSome(self.contentHeightPercent, s.contentHeightPercent)
  if not s.animationOptions.isNil:
    self.animationOptions = AnimationOptions(duration: s.animationOptions.duration, delay: s.animationOptions.delay, iterationCount: s.animationOptions.iterationCount, easingFunction: s.animationOptions.easingFunction, direction: s.animationOptions.direction, fillMode: s.animationOptions.fillMode)
  for k, v in s.layoutProperties: self.layoutProperties[k] = v
  for k, d in s.customDirectives:
    if d.value.isNil or d.value.kind == vkNone: self.customDirectives.del(k)
    else: self.customDirectives[k] = d
proc clone*(self: Style): Style =
  result = newStyle()
  result.apply(self)

proc filtersEqual(a, b: seq[Filter]): bool =
  if a.len != b.len: return false
  for i in 0 ..< a.len:
    if a[i] == b[i]: continue
    if a[i].isNil or b[i].isNil: return false
    if a[i] of DropShadow and b[i] of DropShadow:
      let x = DropShadow(a[i]); let y = DropShadow(b[i])
      if x.distance != y.distance or x.angle != y.angle or x.color != y.color or x.alpha != y.alpha or
         x.blurX != y.blurX or x.blurY != y.blurY or x.strength != y.strength or x.quality != y.quality or
         x.inner != y.inner:
        return false
    elif $a[i].type != $b[i].type: return false
  true

proc equalTo*(self, other: Style): bool =
  ## Field-wise equality (refs compare by identity except filters/animation options which compare by value).
  if self.isNil or other.isNil: return self.isNil and other.isNil
  if self == other: return true          # the same (shared) object
  for name, a, b in fieldPairs(self[], other[]):
    when name == "filter":
      if not filtersEqual(a, b): return false
    elif name == "animationOptions":
      if a.isNil != b.isNil: return false
      if not a.isNil and (a.duration != b.duration or a.delay != b.delay or a.iterationCount != b.iterationCount or
                          a.easingFunction != b.easingFunction or a.direction != b.direction or a.fillMode != b.fillMode):
        return false
    elif name == "customDirectives":
      if a.len != b.len: return false
    elif compiles(a == b):
      if a != b: return false
  true
