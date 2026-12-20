## Abstract syntax tree nodes describing declarative component templates, styles, and layouts.

import std/[options, tables, strutils]

type
  ComponentStyleInfo* = object
    scope*: string
    style*: string

  LayoutInfo* = ref object
    `type`*: string
    properties*: Table[string, string]

  ValidatorInfo* = object
    `type`*: string
    properties*: Table[string, string]

  ComponentInfo* = ref object
    filename*: string
    namespace*: string
    `type`*: string
    id*: string
    left*, top*: Option[float]
    width*, height*: Option[float]
    percentWidth*, percentHeight*: Option[float]
    contentWidth*, contentHeight*: Option[float]
    percentContentWidth*, percentContentHeight*: Option[float]
    text*: string
    style*: string
    styleNames*: string
    composite*: Option[bool]
    layoutName*: string
    direction*: string
    condition*: string
    resolvedClassName*: string
    properties*: OrderedTable[string, string]   ## document order matters (e.g. slider center then pos)
    parent*: ComponentInfo
    children*: seq[ComponentInfo]
    layout*: LayoutInfo
    validators*: seq[ValidatorInfo]
    scriptlets*: seq[string]
    styles*: seq[ComponentStyleInfo]
    data*: string
    dataItems*: seq[Table[string, string]]

proc newComponentInfo*(): ComponentInfo =
  ComponentInfo(
    filename: "",
    namespace: "",
    `type`: "",
    id: "",
    left: none(float), top: none(float),
    width: none(float), height: none(float),
    percentWidth: none(float), percentHeight: none(float),
    contentWidth: none(float), contentHeight: none(float),
    percentContentWidth: none(float), percentContentHeight: none(float),
    text: "",
    style: "",
    styleNames: "",
    composite: none(bool),
    layoutName: "",
    direction: "",
    condition: "",
    resolvedClassName: "",
    properties: initOrderedTable[string, string](),
    parent: nil,
    children: @[],
    layout: nil,
    validators: @[],
    scriptlets: @[],
    styles: @[],
    data: ""
  )

proc findRootComponent*(self: ComponentInfo): ComponentInfo =
  var cur = self
  while not cur.parent.isNil:
    cur = cur.parent
  cur
