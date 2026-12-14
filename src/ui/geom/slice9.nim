## 9-slice grid generation for scalable textures and skin borders.

import ./rectangle

type
  Slice9Rects* = object
    src*: seq[Rectangle]
    dst*: seq[Rectangle]

proc buildSrcRects*(bitmapWidth: float, bitmapHeight: float, slice: Rectangle): seq[Rectangle] =
  let x1 = slice.left
  let y1 = slice.top
  let x2 = slice.right
  let y2 = slice.bottom

  result = newSeqOfCap[Rectangle](9)
  result.add(newRectangle(0, 0, x1, y1))                           # top-left
  result.add(newRectangle(x1, 0, x2 - x1, y1))                    # top-center
  result.add(newRectangle(x2, 0, bitmapWidth - x2, y1))           # top-right

  result.add(newRectangle(0, y1, x1, y2 - y1))                    # middle-left
  result.add(newRectangle(x1, y1, x2 - x1, y2 - y1))              # middle-center
  result.add(newRectangle(x2, y1, bitmapWidth - x2, y2 - y1))     # middle-right

  result.add(newRectangle(0, y2, x1, bitmapHeight - y2))          # bottom-left
  result.add(newRectangle(x1, y2, x2 - x1, bitmapHeight - y2))   # bottom-center
  result.add(newRectangle(x2, y2, bitmapWidth - x2, bitmapHeight - y2)) # bottom-right

proc buildDstRects*(w: float, h: float, srcRects: seq[Rectangle]): seq[Rectangle] =
  result = newSeqOfCap[Rectangle](9)

  result.add(newRectangle(0, 0, srcRects[0].width, srcRects[0].height))
  result.add(newRectangle(srcRects[0].width, 0, w - srcRects[0].width - srcRects[2].width, srcRects[1].height))
  result.add(newRectangle(w - srcRects[2].width, 0, srcRects[2].width, srcRects[2].height))

  result.add(newRectangle(0, srcRects[0].height, srcRects[3].width, h - srcRects[0].height - srcRects[6].height))
  result.add(newRectangle(srcRects[3].width, srcRects[0].height, w - srcRects[3].width - srcRects[5].width, h - srcRects[1].height - srcRects[7].height))
  result.add(newRectangle(w - srcRects[5].width, srcRects[2].height, srcRects[5].width, h - srcRects[2].height - srcRects[8].height))

  result.add(newRectangle(0, h - srcRects[6].height, srcRects[6].width, srcRects[6].height))
  result.add(newRectangle(srcRects[6].width, h - srcRects[7].height, w - srcRects[6].width - srcRects[8].width, srcRects[7].height))
  result.add(newRectangle(w - srcRects[8].width, h - srcRects[8].height, srcRects[8].width, srcRects[8].height))

proc buildRects*(w: float, h: float, bitmapWidth: float, bitmapHeight: float, slice: Rectangle): Slice9Rects =
  let src = buildSrcRects(bitmapWidth, bitmapHeight, slice)
  let dst = buildDstRects(w, h, src)
  Slice9Rects(src: src, dst: dst)
