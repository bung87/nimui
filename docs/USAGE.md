# Using nimui

## Setup

```sh
nimble install --depsOnly  # installs the pinned Pixie stack
```
Dependencies are resolved from the Nimble package directory. nimui is **not yet
installable as a nimble library**: put your app inside the repo (e.g. `examples/myapp/app.nim`) and import the toolkit with
relative paths as the examples do.
Native apps load `libSDL3` at run time; put its folder on `LD_LIBRARY_PATH` (the helper scripts use `$SDL_LIB`).

**First app** (`examples/minimal.nim`, native and browser):
```nim
import nimui
let app = newAppImpl()
app.init(proc() =
  discard screen.instance().addComponent(fromString("""<vbox padding="16"><label text="Hello"/><button text="Click me"/></vbox>""")))
app.start()
```
* Native: `nim c -d:release -r app.nim` (set `LD_LIBRARY_PATH` to the SDL3 lib dir). Window options: `app.options.title/width/height/minWidth/minHeight/onCloseRequest/onScaleChanged`.
* Browser: `nim js -d:release -d:nimStringHash2 -o:app.js app.nim`, load `app.js` from a page; `tools/explorer/build_web.sh out/` shows a full build (esbuild + hash patch).
* Imports: `import nimui` covers the common modules; the rest is `import nimui/<folder>/<module>`.

**The model**: XML (`fromString` / `fromFile`) -> component tree; `findComponent[T](root, id)`; `c.registerEvent(EventClick, proc(e: MouseEvent) = ...)`;
style with CSS (`style="..."`, `styleName`, `styleSheet().parse(css, name)`, themes `default` / `dark` via `changeTheme`).

**Where to learn the rest**: the explorer (`EXPLORER_VIEW=i ./explorer`, or `docs/EXAMPLES.md`) shows every component with its XML;
`docs/DEFAULT_CSS.md` shows its default look and states; `docs/API.md` lists the Nim API. HiDPI: `NIMUI_SCALE=2` natively; sizes set from code go through `px(n)`.
