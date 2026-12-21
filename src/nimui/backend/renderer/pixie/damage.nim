## Damage tracking for the native (pixie) renderer.
##
## The old loop rasterised the whole window on every dirty frame (mouse moves included) and uploaded all of it.
## Here every visible component keeps a *paint signature* (what its own ops are built from: geometry, style identity,
## text, image, opacity, clip). A frame walks the tree like `collect` does, compares the signatures and unions the
## old and new paint rectangles of everything that changed (or appeared / disappeared) into one damage rectangle.
## Nothing changed -> nothing is rasterised or presented; otherwise only that rectangle is re-rendered (culled ops,
## small layer) and copied into the frame buffer, and the platform uploads just that rectangle.
##
## Components whose pixels cannot be derived from a signature (text inputs: caret, selection, scrolling; anything a
## custom renderer draws: canvas) are *volatile*: their rectangle is damaged on every rendered frame.
##
## Debug: NIMUI_DAMAGE_CHECK=1 renders every frame in full as well and reports pixels that differ from the incremental
## result (a missing field in the signature shows up there); NIMUI_FULLREDRAW=1 switches damage tracking off.
import std/[os, hashes, tables]
import pixie
import ../../../core/component
import ../../../core/screen
import ../../../styles/style
import ../../text_base
import ./component_impl
import ./font_data

type
  PaintSig = ref object of RootObj
    stamp: int
    valid: bool
    style: Style
    textStyle: Style
    font: FontData
    buf, tintBuf: ImageBuffer
    text: string
    align: string
    tintKey: string
    nums: array[25, float]
    rect: tuple[x0, y0, x1, y1: float]

  Rect4* = tuple[x0, y0, x1, y1: int]
  Damage* = object
    full*: bool
    empty*: bool
    rects*: seq[Rect4]          ## disjoint-ish rectangles to re-render (usually 1..4)

type
  DamageState* = ref object     ## per window (multi-window: the platform swaps it with the rest of the window context)
    stamp: int
    prev: seq[PaintSig]
    invalidAll: bool

proc newDamageState*(): DamageState = DamageState(invalidAll: true)

var
  gS = newDamageState()
  gDisabled = getEnv("NIMUI_FULLREDRAW").len > 0
  gCheck* = getEnv("NIMUI_DAMAGE_CHECK").len > 0
  gStats*: tuple[frames, skipped, partial, full: int, area: int]

proc invalidateAllPaint*() = gS.invalidAll = true
proc damageState*(): DamageState = gS
proc useDamageState*(s: DamageState) = gS = s

proc isVolatile(c: Component): bool =
  if not c.textInput.isNil: return true
  for r in customRenderers:
    if r.test(c): return true
  false

proc fill(nums: var array[25, float], c: Component, x, y: float, idx: int) =
  nums[24] = float(idx)      # stacking order among the siblings: a window brought to front changes no geometry
  nums[0] = x; nums[1] = y; nums[2] = c.width(); nums[3] = c.height()
  nums[4] = c.calcOpacity()
  let clip = c.componentClipRect
  if clip.isNil:
    nums[5] = -1; nums[6] = -1; nums[7] = -1; nums[8] = -1
  else:
    nums[5] = clip.left; nums[6] = clip.top; nums[7] = clip.width; nums[8] = clip.height
  let td = c.textDisplay
  if not td.isNil:
    nums[9] = td.leftVal; nums[10] = td.topVal; nums[11] = td.widthVal; nums[12] = td.textWidthVal
    nums[13] = td.implFontSize; nums[14] = float(td.implColor); nums[15] = td.textHeightVal
  else:
    for i in 9 .. 15: nums[i] = 0
  let im = c.imageDisplay
  if not im.isNil:
    nums[16] = im.leftVal; nums[17] = im.topVal; nums[18] = im.imageWidthVal; nums[19] = im.imageHeightVal
    nums[20] = im.sx; nums[21] = im.sy; nums[22] = im.sw; nums[23] = im.sh
  else:
    for i in 16 .. 23: nums[i] = 0

proc sigOf(c: Component): PaintSig =
  if c.backendData.isNil: c.backendData = PaintSig()
  PaintSig(c.backendData)

proc same(s: PaintSig, c: Component, nums: array[25, float]): bool =
  if not s.valid or s.style != c.style or s.nums != nums: return false
  let td = c.textDisplay
  if not td.isNil:
    if s.textStyle != td.textStyleVal or s.font != td.implFont or s.text != td.textVal or s.align != td.implTextAlign: return false
  elif s.text.len > 0 or not s.textStyle.isNil: return false
  let im = c.imageDisplay
  if not im.isNil:
    if s.buf != im.buffer or s.tintBuf != im.tintBuf or s.tintKey != im.tintKey: return false
  elif not s.buf.isNil: return false
  true

proc record(s: PaintSig, c: Component, nums: array[25, float]) =
  s.valid = true; s.style = c.style; s.nums = nums
  let td = c.textDisplay
  if not td.isNil:
    s.textStyle = td.textStyleVal; s.font = td.implFont; s.text = td.textVal; s.align = td.implTextAlign
  else:
    s.textStyle = nil; s.font = nil; s.text = ""; s.align = ""
  let im = c.imageDisplay
  if not im.isNil: s.buf = im.buffer; s.tintBuf = im.tintBuf; s.tintKey = im.tintKey
  else: s.buf = nil; s.tintBuf = nil; s.tintKey = ""

type Acc = object
  rects: seq[tuple[x0, y0, x1, y1: float]]
  seen: seq[PaintSig]

proc area(r: tuple[x0, y0, x1, y1: float]): float = max(0.0, r.x1 - r.x0) * max(0.0, r.y1 - r.y0)
proc union(a, b: tuple[x0, y0, x1, y1: float]): tuple[x0, y0, x1, y1: float] =
  (min(a.x0, b.x0), min(a.y0, b.y0), max(a.x1, b.x1), max(a.y1, b.y1))

proc add(a: var Acc, r: tuple[x0, y0, x1, y1: float]) =
  # cheap first merge: contained in / growing the most recent rectangles keeps the list short while walking
  for i in countdown(a.rects.high, max(0, a.rects.len - 4)):
    let u = union(a.rects[i], r)
    if area(u) <= area(a.rects[i]) + area(r) * 1.0 + 64:
      a.rects[i] = u
      return
  a.rects.add r

proc consolidate(rs: var seq[tuple[x0, y0, x1, y1: float]]) =
  ## merge rectangles while the union wastes little (<= 30% over the two parts), then cap the count
  var changed = true
  while changed:
    changed = false
    var i = 0
    while i < rs.len and not changed:
      var j = i + 1
      while j < rs.len:
        let u = union(rs[i], rs[j])
        if area(u) <= (area(rs[i]) + area(rs[j])) * 1.3 + 64:
          rs[i] = u; rs.delete(j); changed = true; break
        inc j
      inc i
  while rs.len > 6:      # too many: merge the pair whose union is the smallest
    var bi = 0; var bj = 1; var best = 1e30
    for i in 0 ..< rs.len:
      for j in i + 1 ..< rs.len:
        let g = area(union(rs[i], rs[j])) - area(rs[i]) - area(rs[j])
        if g < best: best = g; bi = i; bj = j
    rs[bi] = union(rs[bi], rs[bj]); rs.delete(bj)

proc walk(c: Component, idx: int, sw, sh: float, a: var Acc) =
  ## mirrors component_impl.collect: the same components are visited, in the same cases pruned
  if not c.isReady or c.hidden: return
  if c.style.isNil: return
  let (x, y) = c.screenXY()
  if x > sw or y > sh or x + c.width() < 0 or y + c.height() < 0: return    # offscreen (collect: isOffscreen)
  var nums: array[25, float]
  nums.fill(c, x, y, idx)
  let s = c.sigOf()
  s.stamp = gS.stamp
  a.seen.add s
  let r = c.paintRect()
  if not s.same(c, nums):
    if s.valid: a.add s.rect          # where it was
    a.add r                           # where it is now
    s.record(c, nums)
  elif isVolatile(c):
    a.add r
  s.rect = r
  var i = 0
  for ch in c.childComponents:
    walk(ch, i, sw, sh, a)
    inc i

proc computeDamage*(target: pixie.Image): Damage =
  ## compares the tree with what was painted last time; the caller renders `result`
  inc gS.stamp
  let sw = float(target.width); let sh = float(target.height)
  var a: Acc
  var ri = 0
  for root in screen.instance().rootComponents:
    walk(root, ri, sw, sh, a)
    inc ri
  # signatures that were drawn last frame and are not any more: removed, hidden, scrolled out of the window
  for s in gS.prev:
    if s.stamp != gS.stamp and s.valid:
      a.add s.rect
      s.valid = false
  gS.prev = a.seen
  if gS.invalidAll or gDisabled:
    gS.invalidAll = false
    return Damage(full: true)
  if a.rects.len == 0: return Damage(empty: true)
  a.rects.consolidate()
  var total = 0
  for r in a.rects:
    let x0 = max(0, int(r.x0)); let y0 = max(0, int(r.y0))
    let x1 = min(target.width, int(r.x1) + 1); let y1 = min(target.height, int(r.y1) + 1)
    if x1 > x0 and y1 > y0:
      result.rects.add (x0, y0, x1, y1)
      total += (x1 - x0) * (y1 - y0)
  if result.rects.len == 0: return Damage(empty: true)
  # most of the window anyway: a full render avoids the culling overhead
  if total * 10 > target.width * target.height * 6: return Damage(full: true)
  gStats.area += total
