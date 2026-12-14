## Applies parsed CSS directives onto a Style (the "cascade" leaf step).

import std/[tables, options, strutils]
import ./style
import ./value
import ./value_tools
import ./css_filters
import ../filters/filter
import ./elements/directive
import ../util/variant

proc px(v: Value): Option[float] =
  if v.isNil: return none(float)
  calcDimension(v)

proc compParts(v: Value): seq[Value] =
  if v.isNil: return @[]
  if v.kind == vkComposite: v.compList else: @[v]

proc colorOf(v: Value): Option[int] =
  if v.isNil: return none(int)
  case v.kind
  of vkColor: some(v.colVal)
  of vkCall:
    let r = call(v.fnName, v.fnArgs)
    if r.isNumber: some(int(r.toNumber())) else: none(int)
  else: none(int)

proc strOf(v: Value): Option[string] =
  if v.isNil: return none(string)
  case v.kind
  of vkString: some(v.strVal)
  of vkConstant: some(v.constVal)
  else: none(string)

proc boolOf(v: Value): Option[bool] =
  if v.isNil: return none(bool)
  case v.kind
  of vkBool: some(v.boolVal)
  of vkConstant: some(v.constVal == "true")
  else: none(bool)

proc box4(v: Value, a, b, c, d: var Option[float]) =
  ## CSS 1-4 value shorthand: top right bottom left
  let p = compParts(v)
  var f: seq[Option[float]]
  for x in p: f.add px(x)
  case f.len
  of 1: a = f[0]; b = f[0]; c = f[0]; d = f[0]
  of 2: a = f[0]; c = f[0]; b = f[1]; d = f[1]
  of 3: a = f[0]; b = f[1]; d = f[1]; c = f[2]
  of 4: a = f[0]; b = f[1]; c = f[2]; d = f[3]
  else: discard

proc sizeProp(v: Value, abs, pct: var Option[float]) =
  let p = percent(v)
  if p.isSome: pct = p; abs = none(float)
  else:
    let x = px(v)
    if x.isSome: abs = x; pct = none(float)

proc border(self: Style, v: Value, side: string) =
  var size = none(float); var col = none(int); var sty = none(string)
  for part in compParts(v):
    if part.kind == vkDimension or part.kind == vkNumber: size = px(part)
    elif part.kind == vkColor or part.kind == vkCall: col = colorOf(part)
    elif part.kind == vkConstant: sty = strOf(part)
  if v.kind == vkConstant and v.constVal == "none": size = some(0.0)
  case side
  of "": 
    if size.isSome: self.borderSize = size
    if col.isSome: self.borderColor = col
  of "top": (if size.isSome: self.borderTopSize = size); (if col.isSome: self.borderTopColor = col)
  of "left": (if size.isSome: self.borderLeftSize = size); (if col.isSome: self.borderLeftColor = col)
  of "bottom": (if size.isSome: self.borderBottomSize = size); (if col.isSome: self.borderBottomColor = col)
  of "right": (if size.isSome: self.borderRightSize = size); (if col.isSome: self.borderRightColor = col)
  else: discard
  if sty.isSome: self.borderStyle = sty

proc applyDirective*(self: Style, d: Directive) =
  let v = d.value
  if v.isNil: return
  if d.directive.startsWith("animation-") and self.animationOptions.isNil:
    self.animationOptions = newAnimationOptions()
  case d.directive
  of "left": self.left = px(v)
  of "top": self.top = px(v)
  of "width":
    # Haxe mergeDirectives: autoWidth/width/percentWidth are all (re)assigned, so a later
    # `width: auto` clears an earlier `width: 100%` (and vice versa)
    self.autoWidth = if v.constant("auto"): some(true) else: none(bool)
    self.width = none(float); self.percentWidth = none(float)
    if not v.constant("auto"): sizeProp(v, self.width, self.percentWidth)
  of "height":
    self.autoHeight = if v.constant("auto"): some(true) else: none(bool)
    self.height = none(float); self.percentHeight = none(float)
    if not v.constant("auto"): sizeProp(v, self.height, self.percentHeight)
  of "min-width": sizeProp(v, self.minWidth, self.minPercentWidth)
  of "min-height": sizeProp(v, self.minHeight, self.minPercentHeight)
  of "max-width": sizeProp(v, self.maxWidth, self.maxPercentWidth)
  of "max-height": sizeProp(v, self.maxHeight, self.maxPercentHeight)
  of "initial-width": sizeProp(v, self.initialWidth, self.initialPercentWidth)
  of "initial-height": sizeProp(v, self.initialHeight, self.initialPercentHeight)
  of "padding": box4(v, self.paddingTop, self.paddingRight, self.paddingBottom, self.paddingLeft)
  of "padding-top": self.paddingTop = px(v)
  of "padding-left": self.paddingLeft = px(v)
  of "padding-right": self.paddingRight = px(v)
  of "padding-bottom": self.paddingBottom = px(v)
  of "margin": box4(v, self.marginTop, self.marginRight, self.marginBottom, self.marginLeft)
  of "margin-top": self.marginTop = px(v)
  of "margin-left": self.marginLeft = px(v)
  of "margin-right": self.marginRight = px(v)
  of "margin-bottom": self.marginBottom = px(v)
  of "spacing":
    let p = compParts(v)
    if p.len >= 1: self.horizontalSpacing = px(p[0]); self.verticalSpacing = px(p[^1])
  of "horizontal-spacing": self.horizontalSpacing = px(v)
  of "vertical-spacing": self.verticalSpacing = px(v)
  of "color": self.color = colorOf(v)
  of "background-color":
    let p = compParts(v)
    if p.len >= 2 and colorOf(p[0]).isSome and colorOf(p[1]).isSome:
      self.backgroundColor = colorOf(p[0]); self.backgroundColorEnd = colorOf(p[1])
      if self.backgroundGradientStyle.isNone: self.backgroundGradientStyle = some("vertical")
    else:
      self.backgroundColor = colorOf(v)
      self.backgroundColorEnd = none(int)
  of "background-color-end": self.backgroundColorEnd = colorOf(v)
  of "background-gradient-style": self.backgroundGradientStyle = strOf(v)
  of "background-opacity": (if v.kind == vkNumber: self.backgroundOpacity = some(v.numVal))
  of "background-image": self.backgroundImage = variant(v)
  of "background-image-repeat": self.backgroundImageRepeat = strOf(v)
  of "background-position-x": self.backgroundPositionX = px(v)
  of "background-position-y": self.backgroundPositionY = px(v)
  of "background-image-clip": box4(v, self.backgroundImageClipTop, self.backgroundImageClipRight, self.backgroundImageClipBottom, self.backgroundImageClipLeft)
  of "background-image-slice": box4(v, self.backgroundImageSliceTop, self.backgroundImageSliceRight, self.backgroundImageSliceBottom, self.backgroundImageSliceLeft)
  of "background-width": sizeProp(v, self.backgroundWidth, self.backgroundWidthPercent)
  of "background-height": sizeProp(v, self.backgroundHeight, self.backgroundHeightPercent)
  of "border": self.border(v, "")
  of "border-top": self.border(v, "top")
  of "border-left": self.border(v, "left")
  of "border-bottom": self.border(v, "bottom")
  of "border-right": self.border(v, "right")
  of "border-color": self.borderColor = colorOf(v)
  of "border-top-color": self.borderTopColor = colorOf(v)
  of "border-left-color": self.borderLeftColor = colorOf(v)
  of "border-bottom-color": self.borderBottomColor = colorOf(v)
  of "border-right-color": self.borderRightColor = colorOf(v)
  of "border-size", "border-width":
    # Haxe Style.mergeDirectives: `border: none` (VNone) zeroes the uniform size and every side
    if not v.isNil and v.kind == vkNone:
      self.borderSize = some(0.0); self.borderTopSize = some(0.0); self.borderLeftSize = some(0.0)
      self.borderBottomSize = some(0.0); self.borderRightSize = some(0.0)
    else: self.borderSize = px(v)
  of "border-top-size": self.borderTopSize = (if not v.isNil and v.kind == vkNone: some(0.0) else: px(v))
  of "border-left-size": self.borderLeftSize = (if not v.isNil and v.kind == vkNone: some(0.0) else: px(v))
  of "border-bottom-size": self.borderBottomSize = (if not v.isNil and v.kind == vkNone: some(0.0) else: px(v))
  of "border-right-size": self.borderRightSize = (if not v.isNil and v.kind == vkNone: some(0.0) else: px(v))
  of "border-radius":
    var tl, tr, br, bl = none(float)
    box4(v, tl, tr, br, bl)
    self.borderRadius = tl
    self.borderRadiusTopLeft = tl; self.borderRadiusTopRight = tr
    self.borderRadiusBottomRight = br; self.borderRadiusBottomLeft = bl
  of "border-top-left-radius": self.borderRadiusTopLeft = px(v)
  of "border-top-right-radius": self.borderRadiusTopRight = px(v)
  of "border-bottom-left-radius": self.borderRadiusBottomLeft = px(v)
  of "border-bottom-right-radius": self.borderRadiusBottomRight = px(v)
  of "border-opacity": (if v.kind == vkNumber: self.borderOpacity = some(v.numVal))
  of "border-style": self.borderStyle = strOf(v)
  of "icon": self.icon = variant(v)
  of "icon-position": self.iconPosition = strOf(v)
  of "horizontal-align": self.horizontalAlign = strOf(v)
  of "vertical-align": self.verticalAlign = strOf(v)
  of "text-align": self.textAlign = strOf(v)
  of "font-name": self.fontName = strOf(v)
  of "font-size": self.fontSize = px(v)
  of "font-bold": self.fontBold = boolOf(v)
  of "font-italic": self.fontItalic = boolOf(v)
  of "font-underline": self.fontUnderline = boolOf(v)
  of "font-strike-through": self.fontStrikeThrough = boolOf(v)
  of "font-weight":
    if v.constant("bold") or (v.kind == vkNumber and v.numVal >= 600): self.fontBold = some(true)
    elif v.constant("normal") or v.kind == vkNumber: self.fontBold = some(false)
  of "font-style": self.fontItalic = some(v.constant("italic"))
  of "text-decoration":
    self.fontUnderline = some(v.constant("underline"))
    self.fontStrikeThrough = some(v.constant("line-through"))
  of "opacity":
    if v.kind == vkNumber: self.opacity = some(v.numVal)
    elif v.kind == vkDimension: self.opacity = some(v.dimVal.value)   # animation key frames carry a bare dimension
  of "clip": self.clip = boolOf(v)
  of "native": self.native = boolOf(v)
  of "hidden": self.hidden = boolOf(v)
  of "display": (if v.constant("none"): self.hidden = some(true) else: self.hidden = some(false))
  of "cursor": self.cursor = strOf(v)
  of "layout": self.layout = strOf(v)
  of "include-in-layout": self.includeInLayout = boolOf(v)
  of "justify-content": self.justifyContent = strOf(v)
  of "word-wrap": self.wordWrap = boolOf(v)
  of "image-rendering": self.imageRendering = strOf(v)
  of "mode": self.mode = strOf(v)
  of "pointer-events": self.pointerEvents = strOf(v)
  of "content-type": self.contentType = strOf(v)
  of "direction": self.direction = strOf(v)
  of "scale-mode": self.scaleMode = strOf(v)
  of "resource": self.resource = strOf(v)
  of "content-width": sizeProp(v, self.contentWidth, self.contentWidthPercent)
  of "content-height": sizeProp(v, self.contentHeight, self.contentHeightPercent)
  of "animation-name": self.animationName = strOf(v)
  of "animation-duration": (let t = v.time(); if t.isSome: self.animationOptions.duration = t.get())
  of "animation-delay": (let t = v.time(); if t.isSome: self.animationOptions.delay = t.get())
  of "animation-iteration-count":
    if v.kind == vkNumber: self.animationOptions.iterationCount = int(v.numVal)
    elif v.constant("infinite"): self.animationOptions.iterationCount = -1
  of "animation-timing-function": (let e = calcEasing(v); if e.isSome: self.animationOptions.easingFunction = e.get())
  of "animation-direction": (let x = strOf(v); if x.isSome: self.animationOptions.direction = x.get())
  of "animation-fill-mode": (let x = strOf(v); if x.isSome: self.animationOptions.fillMode = x.get())
  of "filter":
    self.filter = @[]
    for part in compParts(v):
      if part.kind == vkCall and hasCssFilter(part.fnName):
        let f = getCssFilter(part.fnName)()
        if not f.isNil:
          var details: seq[Variant] = @[]
          for a in part.fnArgs: details.add any(a)
          f.parse(details)
          self.filter.add f
  else:
    self.customDirectives[d.directive] = d

proc applyDirectives*(self: Style, directives: Table[string, Directive]) =
  for _, d in directives:
    self.applyDirective(d)
