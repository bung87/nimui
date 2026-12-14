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
import ../../src/ui/core/[component, screen]
import ../../src/ui/events/mouse_event
import ../../src/ui/runtime_component_builder          # fromString: XML -> components
import ../../src/ui/components/[label, button]
import ../../src/ui/backend/[toolkit_init, app_impl]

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
import ../../src/ui/toolkit
styleSheet().parse(".big { font-size: 24px; }", "mine")   # extra CSS, applies to class="big"
```
Built-in themes: `default` and `dark` — `changeTheme("dark")` (from `backend/toolkit_init`). Inline: `style="…"` in XML or
`c.customStyle` in code. Assets (images, fonts) are embedded at compile time on native and fetched from `assets/` in the browser.

## Running the explorer

```sh
nim c -d:release examples/explorer/explorer.nim            # native (needs assets/ next to the binary, see tools/explorer/build_release.sh)
tools/explorer/build_web.sh out/ && (cd out && python3 -m http.server)   # browser
```
Environment hooks for scripting the native explorer: `EXPLORER_VIEW=<n> EXPLORER_SHOT=<png> EXPLORER_THEME=dark`.
