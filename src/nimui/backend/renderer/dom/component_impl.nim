## DOM render tree: mirrors the component tree into a retained tree of absolutely positioned elements.
##
##   <div root>                       one per root component
##     el (left/top/size)             a component; with a clipRect it is the clipping window ...
##       inner                        ... and `inner` is shifted by -clip.left/-clip.top (Kha scissor semantics)
##         styleEl                    background / gradient / border / radius / shadow
##         sliceEl                    background image cells (1 or 9)
##         imgEl, textEl, <input>, <canvas>
##         child els ...              in child order
##
## Everything has pointer-events:none except native text inputs: mouse input is hit-tested by the
## shared core (backend/input_impl) so behaviour is identical to the SDL backend.
import std/[options, math, dom, strutils]
import ../../../core/component
import ../../../core/image_display
import ../../../geom/rectangle
import ../../../styles/style
import ../../../components/canvas
import ../../../util/render_state
import ../../text_base
import ../../image_data
import ../../web/dom_util
import ./dom_style
import ./text_display_impl
import ./text_input_impl
import ./text_field
import ./component_graphics_impl
import ./aria

type
  DomState = ref object of RootObj
    el, inner, styleEl, sliceEl, imgEl, textEl, canvasEl: Element
    geomKey, styleKey, sliceKey, imgKey, textKey, innerKey, ariaKey: string
    ariaSig: AriaSig
    childEls: seq[Element]
    # incremental sync: what the own layers were last built from (see ownLayerSame)
    hostEl: Element
    ownEls: seq[Element]
    placed: seq[Element]
    fpValid: bool
    fpStyle: style.Style
    fpNums: array[22, float]
    fpBuf: ImageBuffer
    fpFontCss, fpAlign: string
    fpLines: seq[string]
    fpColor: int
    fpSub, fpHasText, fpHasImg, fpUnderline, fpStrike: bool
    canvasRev, canvasW, canvasH: int
    ariaState: int          # 0 = not decided yet, 1 = this kind of component never has aria, 2 = may have aria

proc state(c: Component): DomState =
  if c.backendData.isNil:
    let s = DomState()
    s.el = createEl("div")
    s.el.setAttr("data-nimui", c.nodeName)
    if c.id.len > 0: s.el.setAttr("data-id", c.id)
    c.backendData = s
  DomState(c.backendData)

proc px(v: float): string = $int(v) & "px"

proc rgbCss(rgb: int): string =
  "rgb(" & $((rgb shr 16) and 0xFF) & "," & $((rgb shr 8) and 0xFF) & "," & $(rgb and 0xFF) & ")"

proc placeChildren(host: Element, desired: seq[Element]) =
  ## make host's child list exactly `desired` (in order), touching the DOM only where it differs
  var cur = firstChildOf(host)
  for d in desired:
    if not cur.isNullNode and sameNode(cur, d):
      cur = nextSiblingOf(cur)
    else:
      insertBeforeNode(host, d, cur)       # a nil `cur` appends
  while not cur.isNullNode:
    let nxt = nextSiblingOf(cur)
    removeSelf(cur)
    cur = nxt

proc setIfChanged(e: Element, key: var string, css: string) =
  if key != css:
    key = css
    e.setCss(cstring(css))

proc sameLines(a, b: seq[string]): bool =
  if a.len != b.len: return false
  for i in 0 ..< a.len:
    if a[i] != b[i]: return false
  true

proc collectNums(c: Component, w, h: float, clip: Rectangle, td: TextDisplay, idp: ImageDisplay, nums: var array[22, float]) =
  nums[0] = c.left; nums[1] = c.top; nums[2] = w; nums[3] = h
  if not clip.isNil: (nums[4] = clip.left; nums[5] = clip.top; nums[6] = clip.width; nums[7] = clip.height)
  else: (nums[4] = -1; nums[5] = -1; nums[6] = -1; nums[7] = -1)
  if not td.isNil:
    nums[8] = td.leftVal; nums[9] = td.topVal; nums[10] = td.widthVal; nums[11] = td.textWidthVal; nums[12] = td.implFontSize
  else:
    for i in 8 .. 12: nums[i] = 0
  if not idp.isNil:
    nums[13] = idp.left; nums[14] = idp.top; nums[15] = idp.imageWidthVal; nums[16] = idp.imageHeightVal
    nums[17] = idp.sx; nums[18] = idp.sy; nums[19] = idp.sw; nums[20] = idp.sh
  else:
    for i in 13 .. 20: nums[i] = 0

proc ownLayerSame(s: DomState, c: Component, st: style.Style, w, h: float, clip: Rectangle, td: TextDisplay, idp: ImageDisplay): bool =
  ## true when everything the own layers (geometry, style, background cells, image, text) are built from is what it was
  ## when they were last built: then none of the (string building) work below has to be repeated.
  ## Plain comparisons against the recorded numbers, no allocation: this runs for every component on every frame.
  if not s.fpValid or s.fpStyle != st: return false
  if s.fpNums[0] != c.left or s.fpNums[1] != c.top or s.fpNums[2] != w or s.fpNums[3] != h: return false
  if clip.isNil:
    if s.fpNums[4] != -1.0: return false
  elif s.fpNums[4] != clip.left or s.fpNums[5] != clip.top or s.fpNums[6] != clip.width or s.fpNums[7] != clip.height: return false
  var hasText = false
  if not td.isNil:
    if s.fpNums[8] != td.leftVal or s.fpNums[9] != td.topVal or s.fpNums[10] != td.widthVal or
        s.fpNums[11] != td.textWidthVal or s.fpNums[12] != td.implFontSize: return false
    hasText = td.lines.len > 0 and td.implFontCss.len > 0
  elif s.fpNums[8] != 0.0 or s.fpNums[12] != 0.0: return false
  if hasText != s.fpHasText: return false
  if hasText:
    if td.implColor != s.fpColor or td.implFontCss != s.fpFontCss or td.implTextAlign != s.fpAlign: return false
    if not sameLines(td.lines, s.fpLines): return false
    let tst = td.textStyleVal
    if not tst.isNil:
      if (tst.fontUnderline.isSome and tst.fontUnderline.get()) != s.fpUnderline: return false
      if (tst.fontStrikeThrough.isSome and tst.fontStrikeThrough.get()) != s.fpStrike: return false
    elif s.fpUnderline or s.fpStrike: return false
  var hasImg = false
  if not idp.isNil:
    if s.fpNums[13] != idp.left or s.fpNums[14] != idp.top or s.fpNums[15] != idp.imageWidthVal or s.fpNums[16] != idp.imageHeightVal or
        s.fpNums[17] != idp.sx or s.fpNums[18] != idp.sy or s.fpNums[19] != idp.sw or s.fpNums[20] != idp.sh: return false
    hasImg = not idp.buffer.isNil and idp.imageWidthVal > 0 and idp.imageHeightVal > 0
  elif s.fpNums[13] != 0.0 or s.fpNums[15] != 0.0: return false
  if hasImg != s.fpHasImg: return false
  if hasImg and (idp.buffer != s.fpBuf or idp.isSubImage != s.fpSub): return false
  true

proc recordOwnLayer(s: DomState, c: Component, st: style.Style, w, h: float, clip: Rectangle, td: TextDisplay, idp: ImageDisplay) =
  s.fpValid = true
  s.fpStyle = st
  collectNums(c, w, h, clip, td, idp, s.fpNums)
  s.fpHasText = not td.isNil and td.lines.len > 0 and td.implFontCss.len > 0
  if s.fpHasText:
    s.fpColor = td.implColor; s.fpFontCss = td.implFontCss; s.fpAlign = td.implTextAlign; s.fpLines = td.lines
    let tst = td.textStyleVal
    s.fpUnderline = not tst.isNil and tst.fontUnderline.isSome and tst.fontUnderline.get()
    s.fpStrike = not tst.isNil and tst.fontStrikeThrough.isSome and tst.fontStrikeThrough.get()
  s.fpHasImg = not idp.isNil and not idp.buffer.isNil and idp.imageWidthVal > 0 and idp.imageHeightVal > 0
  if s.fpHasImg: (s.fpBuf = idp.buffer; s.fpSub = idp.isSubImage)

proc sameElements(a, b: seq[Element]): bool =
  if a.len != b.len: return false
  for i in 0 ..< a.len:
    if not sameNode(a[i], b[i]): return false
  true

proc syncComponent(c: Component): Element =
  ## returns the element of `c` (nil when it should not be shown)
  if c.isNil or not c.isReady or c.hidden or c.style.isNil: return nil
  let s = state(c)
  let st = c.style
  let w = c.width()
  let h = c.height()
  let clip = c.componentClipRect
  let hasClip = not clip.isNil

  # --- own layers (geometry, style, background cells, image, text): rebuilt only when their inputs changed
  let td = c.textDisplay
  let idp = c.imageDisplay
  var own: seq[Element]
  var host: Element
  var forcePlace = false
  if ownLayerSame(s, c, st, w, h, clip, td, idp):
    host = s.hostEl            # (s.ownEls is read in place below: copying the list every frame for every component was the main allocation)
  else:
    # --- geometry / clip window
    let opacity = if st.opacity.isSome and st.opacity.get() < 1.0: "opacity:" & $st.opacity.get() & ";" else: ""
    var geom = "position:absolute;pointer-events:none;left:" & px(c.left) & ";top:" & px(c.top) & ";" & opacity & elementFilterCss(st)
    if hasClip:
      geom &= "width:" & px(clip.width) & ";height:" & px(clip.height) & ";overflow:hidden;"
    else:
      geom &= "width:" & px(w) & ";height:" & px(h) & ";"
    setIfChanged(s.el, s.geomKey, geom)
    host = s.el
    if hasClip:
      if s.inner.isNil: s.inner = createEl("div")
      setIfChanged(s.inner, s.innerKey, "position:absolute;pointer-events:none;left:" & $(-int(clip.left)) &
                   "px;top:" & $(-int(clip.top)) & "px;width:" & px(w) & ";height:" & px(h) & ";")
      host = s.inner
    else:
      s.inner = nil

    # --- style layer
    let css = styleCss(st)
    if css.len > 0 and w > 0 and h > 0:
      if s.styleEl.isNil: s.styleEl = createEl("div")
      setIfChanged(s.styleEl, s.styleKey, "position:absolute;pointer-events:none;box-sizing:border-box;left:0;top:0;width:" &
                   px(w) & ";height:" & px(h) & ";" & css)
      own.add s.styleEl
    else:
      s.styleEl = nil; s.styleKey = ""

    # --- background image cells
    let cells = if w > 0 and h > 0: backgroundCells(st, float(int(w)), float(int(h))) else: @[]
    if cells.len > 0:
      if s.sliceEl.isNil: s.sliceEl = createEl("div")
      var key = ""
      let bo = st.backgroundOpacity.get(1.0)
      let pix = st.imageRendering.isSome and ("pixel" in st.imageRendering.get() or "crisp" in st.imageRendering.get())
      for cl in cells: key &= cellCss(cl, bo, pix) & "|"
      if key != s.sliceKey:
        s.sliceKey = key
        s.sliceEl.setCss("position:absolute;pointer-events:none;left:0;top:0;width:" & px(w) & ";height:" & px(h) & ";overflow:hidden;")
        if s.sliceEl.childNodes.len == cells.len:
          # same number of cells (sprite animations such as the spinner only move the background position): update in place
          for i, cl in cells:
            Element(s.sliceEl.childNodes[i]).setCss(cstring(cellCss(cl, bo, pix)))
        else:
          var kids: seq[Element]
          for cl in cells:
            let d = createEl("div")
            d.setCss(cstring(cellCss(cl, bo, pix)))
            kids.add d
          placeChildren(s.sliceEl, kids)
      own.add s.sliceEl
    else:
      s.sliceEl = nil; s.sliceKey = ""

    # --- image display
    if not idp.isNil and not idp.buffer.isNil and idp.imageWidthVal > 0 and idp.imageHeightVal > 0:
      if s.imgEl.isNil: s.imgEl = createEl("div")
      let b = idp.buffer
      let cell =
        if idp.isSubImage: makeCell(b.url, float(b.w), float(b.h), idp.sx, idp.sy, idp.sw, idp.sh,
                                    idp.left, idp.top, idp.imageWidthVal, idp.imageHeightVal)
        else: makeCell(b.url, float(b.w), float(b.h), 0, 0, float(b.w), float(b.h),
                       idp.left, idp.top, idp.imageWidthVal, idp.imageHeightVal)
      let pix = st.imageRendering.isSome and ("pixel" in st.imageRendering.get() or "crisp" in st.imageRendering.get())
      setIfChanged(s.imgEl, s.imgKey, "pointer-events:none;" & cellCss(cell, 1.0, pix))
      own.add s.imgEl
    else:
      s.imgEl = nil; s.imgKey = ""

    # --- text display
    if not td.isNil and td.lines.len > 0 and td.implFontCss.len > 0:
      if s.textEl.isNil: s.textEl = createEl("div")
      let fh = lineHeightFor(td.implFontSize)
      var tx = td.leftVal
      case td.implTextAlign
      of "center": tx += (td.widthVal - td.textWidthVal) / 2 - td.leftVal
      of "right": tx += (td.widthVal - td.textWidthVal) - td.leftVal
      else: discard
      var deco: seq[string]
      let tst = td.textStyleVal
      if not tst.isNil:
        if tst.fontUnderline.isSome and tst.fontUnderline.get(): deco.add "underline"
        if tst.fontStrikeThrough.isSome and tst.fontStrikeThrough.get(): deco.add "line-through"
      let key = "font:" & td.implFontCss & ";line-height:" & $fh & "px;color:" & rgbCss(td.implColor) &
                ";left:" & $tx & "px;top:" & $td.topVal & "px;" &
                (if deco.len > 0: "text-decoration:" & deco.join(" ") & ";" else: "")
      if key != s.textKey:
        s.textKey = key
        s.textEl.setCss(cstring("position:absolute;pointer-events:none;white-space:pre;margin:0;padding:0;" & key))
      let txt = td.lines.join("\n")
      if s.textEl.textContent != cstring(txt): s.textEl.setText(cstring(txt))
      own.add s.textEl
    else:
      s.textEl = nil; s.textKey = ""

    s.hostEl = host
    s.ownEls = own
    if hasClip: placeChildren(s.el, @[host])
    s.placed = @[]                       # the host may be a new element: children must be placed into it again
    forcePlace = true                    # (an empty `placed` equals an empty `desired`: without the flag a layer that just disappeared stayed in the DOM)
    recordOwnLayer(s, c, st, w, h, clip, td, idp)
  if s.ariaState == 0: s.ariaState = (if ariaMayApply(c): 2 else: 1)
  if s.ariaState == 2 and ariaSigUpdate(s.ariaSig, c): applyAria(s.el, s.ariaKey, c)

  # --- native text input
  let ti = c.textInput
  var tiEl: Element = nil
  if not ti.isNil and not ti.tf.isNil and not ti.tf.el.isNil: tiEl = ti.tf.el

  # --- canvas graphics
  var cvEl: Element = nil
  if c of Canvas and not Canvas(c).graphics.isNil and w > 0 and h > 0:
    if s.canvasEl.isNil:
      s.canvasEl = createEl("canvas")
      s.canvasEl.setCss("position:absolute;pointer-events:none;left:0;top:0;")
    let g = Canvas(c).graphics
    if g.revision != s.canvasRev or int(w) != s.canvasW or int(h) != s.canvasH:
      renderGraphicsDom(g, s.canvasEl, int(w), int(h))        # a full repaint: only when the drawing or the size changed
      s.canvasRev = g.revision; s.canvasW = int(w); s.canvasH = int(h)
    cvEl = s.canvasEl
  else:
    s.canvasEl = nil; s.canvasRev = -1

  # --- children: compare the wanted element order with what is placed as we go; a list is only built on a mismatch
  var idx = 0
  var same = true
  var desired: seq[Element]
  template visit(e: Element) =
    if same:
      if idx < s.placed.len and sameNode(s.placed[idx], e): inc idx
      else:
        same = false
        desired = s.placed[0 ..< min(idx, s.placed.len)]
        desired.add e
    else: desired.add e
  for e in s.ownEls: visit(e)
  if not tiEl.isNil:
    if not ti.tf.hl.isNil: visit(ti.tf.hl)     # styled spans: the coloured layer sits behind the transparent textarea
    visit(tiEl)
  if not cvEl.isNil: visit(cvEl)
  for ch in c.childComponents:
    let e = syncComponent(ch)
    if not e.isNil: visit(e)
  if same and idx != s.placed.len:
    same = false; desired = s.placed[0 ..< idx]
  if not same or forcePlace:
    placeChildren(host, desired)
    s.placed = desired
  s.el

proc syncDom*(roots: seq[Component]) =
  ## mirror all root components into the container
  var els: seq[Element]
  for r in roots:
    let e = syncComponent(r)
    if not e.isNil: els.add e
  placeChildren(rootElement(), els)

proc disposeDom*(c: Component) =
  if not c.backendData.isNil:
    removeSelf(DomState(c.backendData).el)
    c.backendData = nil
