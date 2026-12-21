---
name: nimui
description: Write, read and debug UIs with nimui, the Nim port of HaxeUI (XML layouts + CSS styling; native SDL3+Pixie and browser DOM backends). Use for Nim code that imports nimui, XML with tags like vbox/button/tableview/listview, nimui CSS/themes, or fixing toolkit bugs in the nimui repo.
---
# nimui

XML builds a component tree, CSS styles it, Nim code wires events. Same source for native (`nim c`) and browser (`nim js`).
Reference material lives next to this file (`references/`) and in the repo (`docs/`); load only what the task needs.

## Skeleton (native + web)
```nim
import nimui                       # umbrella: core, common components + containers
let app = newAppImpl()
app.options.title = "demo"; app.options.width = 420; app.options.height = 300    # native window
app.init(proc() =
  let root = fromString("""<vbox width="100%" height="100%" style="padding:12px; spacing:8px;">
      <textfield id="name" width="100%"/><button id="go" text="Go"/><label id="out"/></vbox>""")
  discard screen.instance().addComponent(root)
  findComponent[Button](root, "go").registerEvent(EventClick, proc(e: MouseEvent) =
    findComponent[Label](root, "out").text = findComponent[TextField](root, "name").text))
app.start()
```
Components outside the umbrella: `import nimui/components/<x>` (text_field, label, check_box, slider, drop_down, text_area ...).
Build: native `nim c -d:release app.nim` (needs libSDL3 on the library path); web `nim js -d:release -d:nimStringHash2 app.nim`
(+ `tools/explorer/patch_js_hash.js`, see tools/explorer/build_web.sh). Repo checkout: `tools/setup_deps.sh` fetches pixie etc.

## XML rules
* Tag = component (`references/tags.md`; case-insensitive, `h`/`v` short forms: `hslider`). Unknown tag -> plain component + warning.
* Attributes, in this order: `id text width height left top percentWidth percentHeight style styleName layout hidden disabled` ->
  component behaviours/properties (`pos min max selected value placeholder tooltip ...`) -> any CSS property (`color="red"`).
* `style="a:b; c:d"` inline CSS; `styleName="x y"` adds classes; `{{key}}` localized text; `width="50%"` = percent of parent.
* Children: `<data><item .../></data>` feeds lists/dropdowns/tables; `<item-renderer>` = cell/row template (children keyed by `id` = data field).
* The explorer views are the examples: `references/examples.md` (view -> XML -> code). Read the matching `examples/explorer/assets/views/*.xml`.

## Everyday API (all compiled in tools/docs/skill_snippets.nim)
| need | code |
|---|---|
| find | `findComponent[Button](root, "go")` (id; `recursive = true` for deep) |
| text / value | `tf.text`, `cb.selected`, `slider.pos` (float), `dd.selectedIndex`/`dd.text`, `lv.selectedIndex`/`lv.selectedItem`, `c.disabled`, `c.hidden` |
| events | `c.registerEvent(EventClick, proc(e: MouseEvent) = ..)`; also `EventChange` (UIEvent), `EventMenuSelected` (MenuEvent), `EventItemComponentChangeEvent` (ItemEvent). All: `references/events.md` |
| list data | `lv.dataSource = fromSeq[Variant](@[toVariant("A")])`; rows with fields: `newObjectVariant()` + `setField(name, v)`; read `ds.getItem(i).getField("x")` |
| dialogs | `messageBox(msg, title, MessageBoxType.Question, true, proc(b: DialogButton) = ..)`; close via `hideDialog` (never `disposeComponent` on a modal) |
| later / timers | `callLater(proc() = ..)`, `newTimer(ms, proc() = ..)` (`.stop()`); exceptions inside are swallowed |
| style in code | `c.customStyle.backgroundColor = some(0xFFFFFF)`, `c.addClass("x")`, `styleSheet().parse(css, "name")`, `changeTheme("dark")` |
| focus | `tf.focus = true` |
| editable table cells | `<item-renderer><textfield id="name"/></item-renderer>`; edits write into the row data and fire `EventItemComponentChangeEvent` |
| syntax colours | `area.setStyleSpans(highlight(text, "nim"\|"xml"\|"css"\|"json", lightTheme\|darkTheme))` |
| row numbers | `newRowHeader(table, 48.0)` next to the table in an `hbox` |
| extra OS window (native) | `app.openWindow("T", 400, 300, proc(w: NativeWindow) = discard w.addComponent(ui))` |

## Styling
`references/default-css.md` (repo: docs/DEFAULT_CSS.md) = what every component does by default (rules, states, theme `$variables`). Supported properties:
`references/css-properties.md`. Later rule wins at equal specificity; `main.xml`-style `<style>` blocks load after the theme CSS.
States: `:hover :down :active :disabled :selected ...`. HiDPI: sizes from code go through `px(n)`; XML/CSS sizes are scaled for you.
Full-bleed tab pages: `.tabview > .tabview-content { padding:0; border:none }` (docs/THEMING_NOTES.md).

## Debug / test
* Env (native): `NIMUI_SCALE=2`, `NIMUI_FRAMESTATS=1` (fps, raster/present ms, damage counters), `NIMUI_FULLREDRAW=1` (disable dirty rects),
  `NIMUI_DAMAGE_CHECK=1` (compare incremental vs full frames), `NIMUI_RENDER_DRIVER=software`. Explorer: `EXPLORER_VIEW=i EXPLORER_SHOT=f.png EXPLORER_THEME=dark`.
* Headless render of XML: `tools/render_xml.nim layout.xml out.png`. Behaviour tests inject SDL events (`tools/test_*_live.nim`; model: `test_table_live.nim`).
* Browser: `tools/js/test.sh`, `tools/explorer/web_guard.js <dir>`, `web_scan.js` (screenshots of all views).
* Gate order after a core change: native regression (`tools/runall.sh`, ~30 min), browser suite, `check_backends.sh`, explorer pixel diff.

## Pitfalls (each bit someone)
* Nim JS: strings are arrays -> avoid char-by-char string building in hot paths; closures made in a `for` body share one variable (use a helper proc); `int64` is BigInt.
* Shared `Style` objects are cached: never mutate, `clone()` first. `customStyle` is lazy (`customStyleRaw.isNil`).
* Port from the Haxe source (HaxeUI) faithfully; read the Haxe class before changing behaviour. Fix toolkit bugs in the toolkit, never with explorer-only hacks.
* `out`, `result` ... are Nim keywords/idents: don't name locals `out`.
* A modal `Dialog` disposed directly leaves its blocker on screen: use `hideDialog`.
* DOM renderer is incremental: any input of a component's own layers must be in the fingerprint (`ownLayerSame`), and "had a layer -> has none" must detach the element.
* Native: no OS menu bar (use `<menubar>`); one `Screen` per OS window, timers run in the main window's context (`app.withWindow(w, ...)`).

## Where things are
`src/nimui/{core,components,containers,layouts,styles,events,data,themes,backend}`; backends = platform (sdl|dom) x renderer (pixie|dom): docs/BACKENDS.md.
Generated refs (also in `references/`: api.md = exported symbols per module, grep it; default-css.md; examples.md; events.md; tags.md; css-properties.md). Regenerate: `python3 tools/docs/gen_docs.py`.
Topic notes: docs/TABLES.md, TEXT_STYLING.md, MULTIWINDOW.md, THEMING_NOTES.md.
