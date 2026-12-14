## One entry of the explorer's navigation tree (port of views/ViewManager.hx ViewInfo).
type
  ViewInfo* = object
    title*, smallIcon*, largeIcon*: string
    viewClass*: string               ## Haxe class name; keys the code-behind registry
    xml*: string                     ## assets-relative path of the view's XML ("" for code-built views)
    relevantFiles*: seq[string]      ## files shown in the code tabs
    group*, subGroup*: string
