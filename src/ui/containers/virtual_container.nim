## Contract defining virtual scrolling metrics and pooled item renderer allocation.

import ../containers/box
import ../core/item_renderer

type
  IVirtualContainer* = concept c
    c.itemWidth is float
    c.itemHeight is float
    c.itemCount is int
    c.variableItemSize is bool
    c.virtual is bool
    c.hscrollPos is float
    c.hscrollMax is float
    c.hscrollPageSize is float
    c.vscrollPos is float
    c.vscrollMax is float
    c.vscrollPageSize is float
    c.itemRenderer is ItemRenderer
