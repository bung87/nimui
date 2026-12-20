## Resolves component XML assets directly from disk files.

import std/[os, strtabs]
import ./resource_resolver
export resource_resolver

type
  FileResourceResolver* = ref object of ResourceResolver
    rootDir*: string

proc newFileResourceResolver*(rootFile: string): FileResourceResolver =
  result = FileResourceResolver()
  result.rootDir = parentDir(rootFile)

method getResourceData*(self: FileResourceResolver, r: string): string =
  let full = if isAbsolute(r): r else: self.rootDir / r
  if fileExists(full): readFile(full) else: ""
