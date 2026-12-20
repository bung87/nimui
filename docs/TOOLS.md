# Tools

Everything lives in `tools/`. Scripts assume the repo root as working directory (they `cd` there themselves) and
that `tools/setup_deps.sh` has been run. `SDL_LIB` = folder with `libSDL3.so` (native/live tests only).

## Tests

| Command | What it does |
|---|---|
| `tools/runall.sh` | Builds and runs all tests (~57; 25–35 min cold). Results in `/tmp/results.txt` (one `PASS`/`FAIL` per test, ends with `DONE`). `ONLY="test_css test_form" tools/runall.sh` runs a subset; if interrupted, `cp /tmp/builds.txt /tmp/builds_prev.txt` and rerun to resume. |
| `nim c -r --noNimblePath tools/test_<name>.nim` | One test. `*_live` tests open a real SDL window: run them through `tools/runlive.sh <binary>` (starts Xvfb). |
| `tools/check_backends.sh` | Compiles the backend matrix: valid platform+renderer pairs build, invalid ones fail with a clear message (expect 6/6). |
| `test_hidpi`, `test_text_edit`, `test_slider_in_scrollview`, `test_optionbox_group`, `test_textarea_scroll` | Regression tests for UI scale, undo/redo/select-all, sliders inside scrolling views, option-box redraw and TextArea wheel scrolling. |
| `tools/js/test.sh` | Browser regression suite for the DOM backend. Needs node + `npm i puppeteer-core @sparticuz/chromium esbuild jsdom` (and `NODE_PATH` pointing at them). Expect `failures: 0`. |

## Rendering / inspection

| Tool | Use |
|---|---|
| `tools/render_xml.nim` | `render_xml <file.xml> <out.png> [w] [h]` — render any XML layout headless to PNG (`DUMP_DEPTH=n` also prints geometry). |
| `tools/dump_style.nim` | Print per-component geometry and computed style. |
| `tools/gallery.sh` | Contact sheet of sample layouts from `tools/gallery_samples.json` (and `xml/`). |
| `tools/demo_window.nim`, `tools/js_*.nim` | Tiny native / browser demos. |

## Component explorer (`tools/explorer/`)

| Script | Use |
|---|---|
| `build_web.sh [outdir]` | Browser build of the explorer (nim js + esbuild). `KEEPNAMES=1` keeps readable names for profiling, `CHECKS=1` keeps runtime bounds checks. |
| `build_release.sh [outdir]` | Release zips: `nimui-explorer-web.zip` and `nimui-explorer-linux-x64.zip`. |
| `gen_registry.py` | Regenerates `examples/explorer/view_table.nim` from the view XML files. |
| `scan.sh`, `scan_app.sh`, `native_shot.sh` | Render / screenshot all views (headless builder, native app, any native binary). |
| `web_scan.js`, `web_shot.js` | Screenshots of every view in the browser build (`web_scan.js <dir> <out> [first] [last] [dark]`) — diff two runs to prove a change did not alter rendering. |
| `web_guard.js <dir>` | Fast guards: option-box drawing, animation churn, canvas cost per frame. |
| `web_slider_mobile.js <dir> [viewportHeight] [mouse]` | Slider drag under mobile emulation (needs a short viewport so the view scrolls). |
| `web_touch.js`, `web_slider_*.js`, `web_list_touch.js`, `web_dropdown_touch.js` | Touch / mobile-emulation scenarios (scrollbars, sliders in scrolling views, list swipes). |

## Performance

| Tool | Use |
|---|---|
| `tools/perf/web_bench.js <dir> [runs] [--update]` | Startup/view-switch/heap benchmark against `budgets.json` (normalised by a calibration loop, so budgets travel between machines). |
| `tools/perf/native_bench.py <binary>` | Native CPU/RSS budgets (`native_budgets.json`); `render_bench.nim` measures ms per full redraw. |
| `tools/explorer/web_perf.js`, `web_views.js` | Load time, per-view switch cost and idle CPU/fps for every view. |
| `tools/explorer/web_profile.js <dir> startup\|viewN\|idleN\|tour` | V8 CPU profile (top self time; `INCL_TOP=n` for inclusive, 3rd arg = callers of a function). |
| `tools/explorer/web_alloc.js <dir> <view\|tour> [secs] [fn]` | Who allocates (sampling heap profiler, with callers). |
| `tools/explorer/web_mutations.js`, `web_trace.js` | DOM mutations while idle; Chrome trace of the page load. |
| `NIMUI_FRAMESTATS=1 ./explorer` | Native: prints frames/s and raster vs present ms per frame. |

Other: `tools/setup_deps.sh` (pinned dependencies), `tools/explorer/patch_js_hash.js` (post-build JS hash patch),
`tools/backend_probe.nim` (compile-only probe for `check_backends.sh`).
