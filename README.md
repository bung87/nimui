# nimui

A **Nim port of [HaxeUI](https://github.com/haxeui)**: describe your UI in XML, style it with CSS, and run the
same application natively (SDL3 + [Pixie](https://github.com/treeform/pixie)) or in the browser (DOM).

> **Work in progress — pre-release (v0.1.0-pre).** APIs, file layout and behaviour will change, some HaxeUI
> features are missing or approximated, and it has only been tested on Linux x64. Expect rough edges and please
> report them in the [issue tracker](https://github.com/ghazalialshafi/nimui/issues).

## What you get

- ~77 HaxeUI components (buttons, sliders, list/table/tree views, dropdowns, menus, tabs, dialogs, pickers, …),
  layouts, drag & drop, animations, localisation, a CSS engine with the HaxeUI default and dark themes.
- XML → component tree at runtime (`fromString`), plus plain Nim construction (`newButton("OK")`).
- Two backends chosen at compile time ([docs/BACKENDS.md](docs/BACKENDS.md)): **sdl + pixie** (native) and
  **dom + dom** (`nim js`, runs in any modern browser, no canvas — real DOM elements, so it is selectable/accessible).
- A port of HaxeUI's **component explorer** (82 views) used as the feature-gap detector.
- HiDPI/Retina: one UI scale for CSS, theme, XML sizes and bitmaps (`@2x` aware), scale-change migration, close/scale hooks.
- Text edit commands (select all / undo / redo) and a ~60-test regression suite, perf benchmarks and browser/touch test tools ([docs/TOOLS.md](docs/TOOLS.md)).

## Quick start

Requirements: Nim ≥ 2.2 (tested 2.2.12), git. Native apps also need the SDL3 shared library
(`libSDL3.so`, tested 3.4.16) on `LD_LIBRARY_PATH` or in a system path. Browser builds need nothing else.

```sh
git clone https://github.com/ghazalialshafi/nimui && cd nimui
tools/setup_deps.sh                       # fetches the pinned Pixie stack into ./deps
export SDL_LIB=/path/to/sdl3/lib          # native only (folder that contains libSDL3.so)
LD_LIBRARY_PATH=$SDL_LIB nim c -d:release -r --noNimblePath examples/hello/hello.nim     # native window
nim js -d:release --noNimblePath -o:hello.js examples/hello/hello.nim                    # browser
```

The browser build only needs `hello.js` plus the `assets/` folder next to a page with
`<script src="hello.js"></script>`. To try everything, build the explorer
(`tools/explorer/build_web.sh out/` → serve `out/`, needs [esbuild](https://esbuild.github.io)), or download the
prebuilt `nimui-explorer-web.zip` from the Releases page.

## A taste

nimui is laid out as a nimble package (`nimui.nimble`, umbrella module `src/nimui.nim`, modules under `src/nimui/`):

```nim
import nimui

let app = newAppImpl()
app.init(proc() =
  discard screen.instance().addComponent(fromString("""
    <vbox padding="16"><label text="Hello"/><button text="Click me"/><slider pos="30"/></vbox>""")))
app.start()
```

Install with `nimble install https://github.com/ghazalialshafi/nimui` (not yet tested against a registry install; inside a
checkout, `tools/setup_deps.sh` fetches the pinned dependencies and `nim.cfg` finds them). The umbrella re-exports the
common core, components and containers; anything else is `import nimui/<path>` (e.g. `nimui/components/calendar`).
Native builds need libSDL3 (see docs/USAGE.md); `nim js` uses the DOM backend. See `examples/minimal.nim`.

More in [docs/USAGE.md](docs/USAGE.md) (tables: editable cells and row headers in [docs/TABLES.md](docs/TABLES.md); syntax highlighting in [docs/TEXT_STYLING.md](docs/TEXT_STYLING.md); several native windows in [docs/MULTIWINDOW.md](docs/MULTIWINDOW.md)); how it is built in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Known limitations

Native: bold needs a Foo-Bold.ttf next to Foo-Regular.ttf (Roboto ships both), no italic face, iframe is a placeholder, whole-window redraw while animating. Browser: dropdown list
touch-scrolling is unverified on real devices. Not ported yet: animated-GIF view, atlas player, some filters,
`selectable` text. See [docs/dev/HANDOFF_PROMPT.md](docs/dev/HANDOFF_PROMPT.md) for the detailed development log.

## Credits & license

MIT — see [LICENSE](LICENSE). nimui is a port of HaxeUI (© Ian Harrigan, MIT); third-party notices and asset
caveats are in [THIRD_PARTY.md](THIRD_PARTY.md). Not affiliated with the HaxeUI project.

© 2026 Ghazali
