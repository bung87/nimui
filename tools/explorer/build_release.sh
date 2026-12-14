#!/bin/bash
# Builds the distributable explorer packages.   usage: tools/explorer/build_release.sh [outdir=/tmp/explorer_release]
#   <out>/nimui-explorer-web.zip           browser build (serve the folder with any static web server)
#   <out>/nimui-explorer-linux-x64.zip     native build (SDL3 + software rasteriser), run.sh starts it
# needs: nim 2.2.x, esbuild (web), the SDL3 shared library (SDL_LIB, default ${SDL_LIB:-})
set -e
cd "$(dirname "$0")/../.."
OUT=${1:-/tmp/explorer_release}; SDL_LIB=${SDL_LIB:-}
rm -rf "$OUT"; mkdir -p "$OUT"
# --- web
tools/explorer/build_web.sh "$OUT/web" >/dev/null
cat > "$OUT/web/README.txt" <<'R'
nimui component explorer (browser build, DOM backend)
Serve this folder with any static web server and open it, e.g.:
    python3 -m http.server 8080      (then open http://localhost:8080/)
Opening index.html directly via file:// may not load the images.
Test hooks in the browser console: explorerShow(i), explorerClick(id), explorerTheme("dark"|"default"), explorerViewCount
nimui is a work in progress. (c) 2026 Ghazali, MIT License. https://github.com/ghazalialshafi/nimui
R
(cd "$OUT" && zip -qr nimui-explorer-web.zip web)
# --- native (O3 + LTO, stripped: -d:release --opt:size is ~2x slower for 1.5 MB less)
P="$OUT/nimui-explorer-linux-x64"; mkdir -p "$P/lib" "$P/assets"
nim c -d:release --passC:-flto --passL:-flto --noNimblePath --hints:off --warnings:off --threads:on -o:"$P/explorer" examples/explorer/explorer.nim 2>&1 | grep -E "\) Error:" || true
strip -s "$P/explorer"
cp -a "$SDL_LIB"/libSDL3.so* "$P/lib/"
for d in icons images atlases fonts; do cp -r examples/explorer/assets/$d "$P/assets/"; done
cat > "$P/run.sh" <<'R'
#!/bin/sh
# nimui component explorer (native). Needs a desktop session (X11 or Wayland).  NIMUI_RENDER_DRIVER=software|opengl picks the SDL renderer.
D="$(cd "$(dirname "$0")" && pwd)"
export LD_LIBRARY_PATH="$D/lib:$LD_LIBRARY_PATH"
exec "$D/explorer" "$@"
R
chmod +x "$P/run.sh"
(cd "$OUT" && zip -qr nimui-explorer-linux-x64.zip nimui-explorer-linux-x64)
ls -la "$OUT"/*.zip | awk '{print $5, $9}'
