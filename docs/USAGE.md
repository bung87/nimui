# Using nimui

## Setup

```sh
tools/setup_deps.sh        # pinned Pixie stack -> ./deps  (nim.cfg already points there)
```
Compile apps with `--noNimblePath` (the repo's `nim.cfg` supplies the paths and `--mm:arc`). nimui is **not yet
installable as a nimble library**: put your app inside the repo (e.g. `examples/myapp/app.nim`) and import the toolkit with
relative paths as the examples do.
Native apps load `libSDL3` at run time; put its folder on `LD_LIBRARY_PATH` (the helper scripts use `$SDL_LIB`).

## App skeleton (works for both backends)

```nim
import ../../src/nimui/core/[component, screen]
import ../../src/nimui/events/mouse_event
import ../../src/nimui/runtime_component_builder          # fromString: XML -> components
import ../../src/nimui/components/[label, button]
import ../../src/nimui/backend/[toolkit_init, app_impl]

let app = newAppImpl()
app.options.title = "demo"; app.options.width = 360; app.options.height = 200   # native only
app.init(proc() =                                      # called once the toolkit is ready
  let root = fromString(xmlString)
  discard screen.instance().addComponent(root)
  findComponent[Button](root, "ok").registerEvent(EventClick, proc(e: MouseEvent) = echo "clicked"))
app.start()                                            # event loop (native) / requestAnimationFrame (browser)
```
Target: `nim c -d:release …` (native) or `nim js -d:release -d:nimStringHash2 -o:app.js …` (browser; the string-hash
flag is important for speed). A complete example is `examples/hello/hello.nim`.

## XML

Tags are HaxeUI's, lower case: `<vbox> <hbox> <grid> <scrollview> <tabview> <listview> <tableview> <treeview>
<dropdown> <slider> <checkbox> <optionbox> <textfield> …`. Attributes set properties (`text`, `pos`, `width="50%"`,
`disabled="true"`, `style="color:red;"`); `<data><item text="A"/></data>` fills list-like components; `id` makes a
component findable with `findComponent[T](root, "id")`.

## Styling and themes

```nim
import ../../src/nimui/toolkit
styleSheet().parse(".big { font-size: 24px; }", "mine")   # extra CSS, applies to class="big"
```
Built-in themes: `default` and `dark` — `changeTheme("dark")` (from `backend/toolkit_init`). Inline: `style="…"` in XML or
`c.customStyle` in code. Assets (images, fonts) are embedded at compile time on native and fetched from `assets/` in the browser.

## HiDPI / UI scale

The SDL backend creates a high-pixel-density window and draws at backing-store pixel size, so text and shapes are sharp on
Retina/HiDPI screens. A single **UI scale** (the display scale of the window's display) is applied to everything sized in
pixels: stylesheet `px` values, theme variables, inline `style="…"`, XML `left/top/width/height` and bitmaps. Mouse
coordinates are converted to backing pixels for you.

- Override: `NIMUI_SCALE=2 ./app`, or `app.options.scaleX = 2.0` before `init`.
- From code, scale pixel sizes you set yourself with `px(10.0)` (`import ui/styles/composite_style_sheet`); `uiScale()` returns the factor.
- Bitmaps are drawn at natural size × scale. For crisp icons ship `name@2x.png` next to `name.png` (used when scale ≥ 1.5).
- `options.minWidth/minHeight` set a minimum window size; `options.onCloseRequest = proc(): bool = ...` can veto closing
  (return `false` to keep the window, e.g. for unsaved changes).
- If the window moves to a display with another scale the theme is re-applied and `options.onScaleChanged(old, new)` is
  called; rebuild any UI whose sizes were computed from the old scale there.
- Browser backend: the browser already handles device pixel ratio; the scale stays 1.0.
- Try it headless: `NIMUI_SCALE=2 render_xml layout.xml out.png`.

## Text edit commands

`import ui/components/text_edit_commands` gives `selectAll(c)`, `undo(c)`, `redo(c)`, `canUndo(c)`, `canRedo(c)` for text
inputs (use them to build an Edit menu). Native: bounded history (200 steps; Ctrl/Cmd+Z, Ctrl+Y, Ctrl+Shift+Z work while
focused); call `c.textInput.tf.clearHistory()` after loading content. Browser: delegated to the input element.

## Running the explorer

```sh
nim c -d:release examples/explorer/explorer.nim            # native (needs assets/ next to the binary, see tools/explorer/build_release.sh)
tools/explorer/build_web.sh out/ && (cd out && python3 -m http.server)   # browser
```
Environment hooks for scripting the native explorer: `EXPLORER_VIEW=<n> EXPLORER_SHOT=<png> EXPLORER_THEME=dark`.
