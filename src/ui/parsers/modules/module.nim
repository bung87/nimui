## Data structure representing a HaxeUI module descriptor file (module.xml).

import std/tables

type
  ModuleResourceEntry* = object
    path*: string
    prefix*: string
    exclusions*: seq[string]
    inclusions*: seq[string]

  ModuleClassEntry* = object
    classPackage*: string
    className*: string
    classFolder*: string
    classFile*: string
    loadAll*: bool

  ModuleThemeStyleEntry* = object
    resource*: string
    styleData*: string
    priority*: float

  ModuleThemeImageEntry* = object
    id*: string
    resource*: string
    priority*: float

  ModuleThemeEntry* = object
    name*: string
    parent*: string
    styles*: seq[ModuleThemeStyleEntry]
    images*: seq[ModuleThemeImageEntry]
    vars*: Table[string, string]

  ModulePropertyEntry* = object
    name*: string
    value*: string

  ModulePreloadEntry* = object
    `type`*: string
    id*: string

  ModuleLocaleEntry* = object
    id*: string
    resources*: seq[string]

  ModuleValidatorEntry* = object
    id*: string
    className*: string
    properties*: Table[string, string]

  ModuleActionInputSourceEntry* = object
    className*: string

  ModuleImageLoaderEntry* = object
    prefix*: string
    pattern*: string
    className*: string
    isDefault*: bool
    singleInstance*: bool

  ModuleCssFunctionEntry* = object
    name*: string
    call*: string

  ModuleCssFilterEntry* = object
    name*: string
    className*: string

  ModuleCssDirectiveEntry* = object
    name*: string
    className*: string

  Module* = ref object
    id*: string
    preloader*: string
    rootPath*: string
    classPath*: string
    priority*: int
    preloadList*: string
    resourceEntries*: seq[ModuleResourceEntry]
    componentEntries*: seq[ModuleClassEntry]
    layoutEntries*: seq[ModuleClassEntry]
    themeEntries*: Table[string, ModuleThemeEntry]
    properties*: seq[ModulePropertyEntry]
    preload*: seq[ModulePreloadEntry]
    locales*: seq[ModuleLocaleEntry]
    validators*: seq[ModuleValidatorEntry]
    actionInputSources*: seq[ModuleActionInputSourceEntry]
    namespaces*: Table[string, string]
    imageLoaders*: seq[ModuleImageLoaderEntry]
    cssFunctions*: seq[ModuleCssFunctionEntry]
    cssFilters*: seq[ModuleCssFilterEntry]
    cssDirectives*: seq[ModuleCssDirectiveEntry]

proc newModule*(): Module =
  Module(
    id: "",
    priority: 0,
    resourceEntries: @[],
    componentEntries: @[],
    layoutEntries: @[],
    themeEntries: initTable[string, ModuleThemeEntry](),
    properties: @[],
    preload: @[],
    locales: @[],
    validators: @[],
    actionInputSources: @[],
    namespaces: initTable[string, string](),
    imageLoaders: @[],
    cssFunctions: @[],
    cssFilters: @[],
    cssDirectives: @[]
  )
