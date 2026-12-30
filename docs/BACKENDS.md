# nimui backends

nimui separates **toolkit logic** (components, layout, styling, events, validation — everything under
`src/nimui` except `backend/`) from **backends** (how pixels reach a screen and how input comes in).
A backend is chosen at compile time; the same application source builds for every backend.

A backend is a **pairing of a platform and a renderer**, both chosen at compile time:

| | what it owns | implementations |
|---|---|---|
| **platform** | window/host, event loop, input events, presenting a frame, cursor, clipboard, native dialogs, text-input hooks | `sdl` (native, SDL3), `dom` (browser) |
| **renderer** | turning the component tree into output: styles, text, images, canvas, assets/fonts, text editing | `pixie` (CPU raster), `dom` (retained element tree) |

Selected by `-d:nimuiPlatform=sdl|dom` and `-d:nimuiRenderer=pixie|dom` (defaults: `sdl`+`pixie` native, `dom`+`dom` on the js target).
Valid pairs today: **sdl + pixie** and **dom + dom**. `tools/check_backends.sh` verifies the matrix (valid pairs compile, invalid
pairs fail with a clear message). A raster renderer (`rasterOutput = true`) can be combined with any platform that presents pixels.

## Layout

```
src/nimui/backend/
  backend_select.nim     platformName / rendererName / rendererDom (+ validation of the names)
  <module>.nim           selector shims; core and apps import these, never the directories below
  platform/sdl/          app_impl.nim   (SDL3 window, events, present, cursors, clipboard, dialogs)
  platform/dom/          app_impl.nim   (DOM listeners, requestAnimationFrame loop, hooks)
  renderer/pixie/        component_impl, pixie_styler, pixie_text, text_*, image_*, assets_*, font_data, text_field, screen_impl, ...
  renderer/dom/          component_impl, dom_style, aria, text_*, image_*, assets_*, font_data, text_field, screen_impl, ...
  web/dom_util.nim       js helpers shared by the browser platform and renderer (incl. the host container element)
  frame_pump.nim         pumpFrame / settle (timers -> deferred calls -> validation), renderer independent
  render_hooks.nim       hooks a renderer fires towards the platform (e.g. a web font finished loading)
  text_base.nim, input_impl.nim, image_cache.nim, ...   shared, backend neutral
```

## The contract

**Renderer -> platform** (`backend/screen_impl`, resolved to the selected renderer):
`FrameBuffer`, `BackgroundColor`, `defaultBackground()`, `newFrameBuffer(w, h)`, `renderFrame(fb, bg)`, `rasterOutput`;
raster renderers also provide `frameWidth/frameHeight/frameStride/framePixels` for the platform to present.
The pixie renderer additionally keeps `renderScreen(image, bg)` (used by tools and headless tests).
A non-raster renderer (DOM) just updates its own output in `renderFrame`.

**Platform -> core**: `AppImpl` (init/start/exit, `AppBase`), calls into the shared input layer
(`handleMouseMove/Button/Wheel`, `handleKey`, `handleTextInput`) and sets the hooks (`setCursorHook`, `clipboardGet/SetHook`,
`fileDialogHook`, `textInputStart/StopHook`, `render_hooks.onFontLoaded`). It never imports a renderer module directly, only
`backend/screen_impl`.

Everything else (input hit-testing/dispatch, timers, validation, focus, animations, CSS, layouts, widgets) is shared.

## Adding a platform (e.g. uirelays, Win32, Wayland, framebuffer)

1. `backend/platform/<name>/app_impl.nim`: window + event loop; translate events to `input_impl`; each frame call
   `pumpFrame(now)`, `renderFrame(fb, bg)` when dirty (see `util/render_state`), then present `framePixels(fb)`.
2. Add the name to `backend_select.nim` (validation) and a branch in the `app_impl` shim, with its pairing rule.
3. Add a row to `tools/check_backends.sh`.

## Adding a renderer (e.g. ThorVG, GPU, command trace)

1. `backend/renderer/<name>/`: the modules listed above (copy `pixie/` for a raster renderer). `screen_impl` must provide the contract.
2. Add the name to `backend_select.nim` and a branch in every renderer shim in `backend/` (they are all the same 8 lines).
3. Core keeps renderer state in `Component.backendData` and the `ImageBuffer` type; extend those under `when`/`rendererName`.

## Render strategies

* **Immediate (pixie renderer)**: each frame walks the tree, builds a display list (clip scissors, styles, images,
  text) and rasterises it into one image that SDL presents.
* **Retained (dom)**: each component owns a `div` (`Component.backendData`). `syncDom` runs only when the shared
  dirty flag is set and diffs geometry, style CSS, text, images and child order into the DOM. All elements
  have `pointer-events:none` (except native `<input>`s) so hit-testing stays in the shared core.
  `componentClipRect` becomes a clipping window element with the content shifted by the clip offset
  (the same semantics as the Kha scissor).

Text metrics deliberately follow Kha (font "size" = ascent+descent in pixels), so both backends produce the
same layout; the DOM backend maps that to CSS `font-size = size * 2048 / (ascent+descent)` (Roboto metrics: ascent 1900, descent 500 of 2048).

## Building for the browser

```
nim js -d:release -o:web/demo.js tools/js_demo.nim     # then open web/index.html
node tools/js/run.js file://$PWD/web/index.html shot.png 800 600   # screenshot via puppeteer-core
```

## DOM backend: assets, fonts, input

* **Images** are served as files (`<page dir>/assets/...`, override with `window.nimuiAssetBase`). Only the pixel size of
  every theme PNG is embedded (read from the file header at compile time), so image info stays synchronous like on
  native. Use `-d:nimuiEmbedImages` to inline the bytes instead (blob URLs). CSS/properties/xml resources are always embedded.


* **Fonts**: the default theme font is Roboto (SIL OFL 1.1, `assets/styles/default/Roboto-Regular.ttf` and `Roboto-Bold.ttf`).
  Native loads the files; the DOM backend registers them as web fonts (family `Roboto`, weights 400/700). A font resource id
  maps to a CSS family (`roboto*` -> Roboto, `arial*` -> Arial/Helvetica/Liberation Sans, `mono*` -> Consolas/DejaVu Sans Mono...).
  **Bold**: a `...-Regular.ttf` font resource automatically loads its `...-Bold.ttf` sibling (both backends); `font-bold` /
  `font-weight >= 600` select it. Italic is a real face only in the browser (no italic file is bundled for pixie).
* **Text input** is a native `<input>`/`<textarea>` (IME, selection, clipboard, mobile keyboards). It is the only element
  with `pointer-events:auto`.
* **Custom UI from the page**: `window.nimuiXml` (see `tools/js_demo.nim`) lets a page provide the XML; the test harness uses it.

## Verifying the DOM backend

`tools/js/` contains a puppeteer-core harness (`npm i puppeteer-core @sparticuz/chromium esbuild`):

* `build.sh app.nim outdir` builds + minifies,
* `run.js` / `xml_shot.js` render a page or an XML file to PNG (compare with `tools/render_xml` for native parity),
* `interact.js` drives real mouse/keyboard events.

## Supported / known gaps (DOM)

* Supported beyond basic widgets: native text inputs, web fonts (FontFace), HiDPI canvas, ARIA roles/states, touch
  (mapped to mouse), open/save file dialogs (file chooser + download), `imageToBytes` (canvas re-encode), clipboard cache.
* Filters: `drop-shadow`/`box-shadow`/`outline` become CSS box-shadow/outline on the style layer;
  `blur`/`brightness`/`contrast`/`grayscale`/`hue-rotate`/`invert`/`saturate` and `backdrop-filter` become CSS `filter`
  on the component element. `tint` has no CSS equivalent and is ignored.
* Per-component painting order is DOM order (style, image, text, children); pixie batches by layer, so exotic overlaps can differ.
* Paste into non-native text fields is not wired (native inputs handle paste themselves).
* Bundle: ~2.9 MB minified / ~410 KB gzipped (the whole widget set is linked).

---

## Optional HarfNim TrueType text path (`-d:nimuiHarfTtf`)

`-d:nimuiHarfTtf` routes `TextDisplay` (labels, button text, table cells, etc.) measurement and drawing through
[`harfnim`](https://github.com/nimbase/harfnim), a pure-Nim HarfBuzz text shaper with TrueType outline decoding and
TrueType bytecode/automatic hinting. Outlines are filled into the same Pixie raster target, so the existing
`TextRenderCache` label bitmap cache still applies.

Install the optional dependency and compile with the flag:

```sh
nimble install "https://github.com/nimbase/harfnim#0.4.0"
nim c -d:nimuiHarfTtf ...
# or via nimble features:
# nimble install nimui[harfnim]  (then compile your app with -d:nimuiHarfTtf)
```

Scope and fallbacks:

- Only TrueType `glyf`/`loca` faces use HarfNim. Those faces load **only** `FontData.harfnimFace` (Pixie `Typeface`
  is skipped entirely so font bytes, tables and Pixie `glyphPaths` are not loaded twice). CFF (`OTTO`) faces keep
  `harfnimFace` nil, load Pixie `Typeface` instead and render through the existing Pixie path unchanged.
- Both `TextDisplay` (labels, buttons, table cells, alignment, wrapping) and `TextField`/`TextInput` (editing width,
  caret/selection positions, styled runs, drawing) route through HarfNim on TrueType faces. For custom drawing
  (charts, etc.) use `drawFontTextLine(img, fontData, emSizePx, text, x, centerY, color, align)` in `pixie_text.nim`,
  which dispatches to HarfNim or Pixie automatically for the loaded `FontData`.
- Shapes runs with HarfNim's default features (kerning, ligatures) and draws with `drawHintedGlyph` (default
  `smLight` target) at 26.6 fixed-point pixel coordinates. Memory use stays bounded by HarfNim's FIFO outline caches
  plus the label-level `TextRenderCache`.

Headless check (runs with or without `-d:nimuiHarfTtf`):

```sh
nim c --threads:on -o:/tmp/test_harf_ttf tools/test_harf_ttf.nim
DYLD_LIBRARY_PATH=/path/to/sdl3/lib /tmp/test_harf_ttf /tmp/harf_ttf.png
nim c --threads:on -d:nimuiHarfTtf -o:/tmp/test_harf_ttf_harf tools/test_harf_ttf.nim   # add harfnim/thetos --path if not installed via nimble
/tmp/test_harf_ttf_harf /tmp/harf_ttf_harf.png
```
