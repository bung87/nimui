## Registers themes (vars, style resources, images) declared in a HaxeUI module.xml <themes> section.
import std/[xmltree, xmlparser, strtabs, strutils, parseutils]
import ./theme_manager
import ./theme_types

proc loadModuleThemes*(moduleXml: string, isBackend = false) =
  let root = parseXml(moduleXml)
  let themes = root.child("themes")
  if themes.isNil: return
  let tm = theme_manager.instance()
  for t in themes:
    if t.kind != xnElement: continue
    let name = t.tag
    let theme = tm.getTheme(name)
    let parent = t.attr("parent")
    if parent.len > 0: theme.parent = parent
    # Haxe XMLParser: priorities chain per theme node (+0.01 each when omitted);
    # backend modules ("haxe/ui/backend/") get -2 (global) / -1 (others) when nothing precedes.
    var lastStyle = 0.0; var hasLastStyle = false
    var lastImage = 0.0; var hasLastImage = false
    for e in t:
      if e.kind != xnElement: continue
      case e.tag
      of "var": tm.setThemeVar(name, e.attr("name"), e.attr("value"))
      of "style":
        var pr = 0.0
        let ps = e.attr("priority")
        if ps.len > 0:
          discard parseFloat(ps, pr); lastStyle = pr; hasLastStyle = true
        elif hasLastStyle:
          lastStyle += 0.01; pr = lastStyle
        elif isBackend:
          pr = (if name == "global": -2.0 else: -1.0); lastStyle = pr; hasLastStyle = true
        tm.addStyleResource(name, e.attr("resource"), pr)
      of "image":
        var pr = 0.0
        let ps = e.attr("priority")
        if ps.len > 0:
          discard parseFloat(ps, pr); lastImage = pr; hasLastImage = true
        elif hasLastImage:
          lastImage += 0.01; pr = lastImage
        elif isBackend:
          pr = (if name == "global": -2.0 else: -1.0); lastImage = pr; hasLastImage = true
        tm.addImageResource(name, e.attr("id"), e.attr("resource"), pr)
      else: discard
