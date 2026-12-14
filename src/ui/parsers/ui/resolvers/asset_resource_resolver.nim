## Resolves template assets via ToolkitAssets.

import ../../../toolkit_assets
import ./resource_resolver
export resource_resolver

type
  AssetResourceResolver* = ref object of ResourceResolver
    rootDir*: string

proc newAssetResourceResolver*(rootPath: string): AssetResourceResolver =
  AssetResourceResolver(rootDir: rootPath)

method getResourceData*(self: AssetResourceResolver, r: string): string =
  toolkit_assets.instance().getText(r)
