## Central styling theme manager loading, prioritizing, and merging CSS definitions and variables.

import ../util/log
import std/[tables, algorithm]
import ../toolkit
import ../toolkit_assets
import ../events/theme_event
import ../events/event_type
import ../util/event_map
import ./theme_types
import ../styles/css_vars
import ../styles/composite_style_sheet
import ../styles/parser
import std/strutils

type
  ThemeManager* = ref object
    themes: Table[string, Theme]
    themeImages: Table[string, ThemeImageEntry]
    events: EventMap
    currentThemeVars*: Table[string, string]

var gThemeManagerInstance: ThemeManager = nil

proc instance*(): ThemeManager =
  if gThemeManagerInstance.isNil:
    gThemeManagerInstance = ThemeManager(
      themes: initTable[string, Theme](),
      themeImages: initTable[string, ThemeImageEntry](),
      events: newEventMap(),
      currentThemeVars: initTable[string, string]()
    )
  gThemeManagerInstance

proc getTheme*(self: ThemeManager, themeName: string): Theme =
  if not self.themes.hasKey(themeName):
    let t = newTheme(themeName)
    self.themes[themeName] = t
    return t
  self.themes[themeName]

proc addStyleResource*(self: ThemeManager, themeName, resourceId: string, priority: float = 0.0, styleData: string = "") =
  let t = self.getTheme(themeName)
  t.styles.add(ThemeEntry(resourceId: resourceId, priority: priority, styleData: styleData))

proc addImageResource*(self: ThemeManager, themeName, id, resourceId: string, priority: float = 0.0) =
  let t = self.getTheme(themeName)
  t.images.add(ThemeImageEntry(id: id, resourceId: resourceId, priority: priority))

proc findTheme*(self: ThemeManager, themeName: string): Theme =
  for name, t in self.themes:
    if name.toLowerAscii() == themeName.toLowerAscii(): return t
  nil

proc setThemeVar*(self: ThemeManager, themeName, varName, varValue: string) =
  self.getTheme(themeName).vars[varName] = varValue

proc buildThemeVars(self: ThemeManager, themeName: string, vars: var Table[string, string]) =
  let t = self.findTheme(themeName)
  if t.isNil: return
  if t.parent.len > 0: self.buildThemeVars(t.parent, vars)
  for k, v in t.vars: vars[k] = v

proc buildThemeEntries(self: ThemeManager, themeName: string, arr: var seq[ThemeEntry]) =
  let t = self.findTheme(themeName)
  if t.isNil: return
  if t.parent.len > 0: self.buildThemeEntries(t.parent, arr)
  for e in t.styles: arr.add e

proc buildThemeImages(self: ThemeManager, themeName: string, arr: var seq[ThemeImageEntry]) =
  let t = self.findTheme(themeName)
  if t.isNil: return
  if t.parent.len > 0: self.buildThemeImages(t.parent, arr)
  for e in t.images: arr.add e

proc applyTheme*(self: ThemeManager, themeName: string) =
  var name = themeName
  if self.findTheme(name).isNil:
    logWarn "WARNING: theme '" & name & "' not found, falling back to default theme"
    name = "default"
  toolkit.styleSheet().clear("default")
  var finalVars = initTable[string, string]()
  self.buildThemeVars("global", finalVars)
  self.buildThemeVars(name, finalVars)
  if styleScale != 1.0:
    for k, v in finalVars.mpairs: v = scaledCssValue(v)
  self.currentThemeVars = finalVars
  css_vars.currentThemeVars = finalVars

  var entries: seq[ThemeEntry] = @[]
  self.buildThemeEntries("global", entries)
  self.buildThemeEntries(name, entries)
  entries.sort(proc(a, b: ThemeEntry): int = cmp(a.priority, b.priority))   # stable
  for e in entries:
    var css = ""
    if e.resourceId.len > 0:
      css = toolkit_assets.instance().getText(e.resourceId)
      discard
    if e.styleData.len > 0: css.add("\n" & e.styleData)
    if css.len > 0: toolkit.styleSheet().parse(css)

  var images: seq[ThemeImageEntry] = @[]
  self.buildThemeImages("global", images)
  self.buildThemeImages(name, images)
  images.sort(proc(a, b: ThemeImageEntry): int = cmp(a.priority, b.priority))
  for img in images: self.themeImages[img.id] = img
  self.events.invoke(EventThemeChanged, ThemeEvent(`type`: "themechanged"))

proc image*(self: ThemeManager, id: string): string =
  if self.themeImages.hasKey(id): self.themeImages[id].resourceId else: ""
