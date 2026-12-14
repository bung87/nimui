# Package
version       = "0.1.0"
author        = "Ghazali"
description   = "A Nim port of HaxeUI: XML/CSS-driven GUI toolkit with SDL3 + Pixie (native) and DOM (browser) backends. Work in progress."
license       = "MIT"
srcDir        = "src"
installDirs   = @["assets"]

# Dependencies
requires "nim >= 2.2.0"
requires "pixie >= 6.1.0"

task setup, "fetch the pinned dependencies into ./deps (used by nim.cfg and tools/*.sh)":
  exec "bash tools/setup_deps.sh"

task test, "run the headless + live regression suite (needs SDL3 and Xvfb for the live tests)":
  exec "bash tools/runall.sh"

task explorer, "build the component explorer for the browser (needs node + esbuild)":
  exec "bash tools/explorer/build_web.sh"
