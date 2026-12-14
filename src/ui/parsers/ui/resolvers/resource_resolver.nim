## Resource resolution interface for fetching inline styles, scripts, and nested sub-templates.

import std/strutils
type
  ResourceResolver* = ref object of RootObj

method getResourceData*(self: ResourceResolver, r: string): string {.base.} = ""

proc extension*(self: ResourceResolver, path: string): string =
  let dot = path.rfind('.')
  if dot != -1: path[dot + 1 .. ^1] else: ""
