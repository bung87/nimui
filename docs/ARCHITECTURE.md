# How nimui works

```
 XML / Nim code ──► component tree ──► validation (style → data → layout) ──► backend
                        ▲   events ◄──────────────────────────────────────────────┘
```

**Toolkit (`src/nimui`, everything except `backend/`)** is a faithful port of haxeui-core: `core/` (Component, screen,
validation), `components/`, `containers/`, `layouts/`, `styles/` (CSS parser + rule index + shared style cache),
`behaviours/` (property binding), `events/`, `data/`, `animation/`, `locale/`, `parsers/` and
`runtime_component_builder.nim` (XML → components). Rule of thumb: when behaviour looks odd, compare with the Haxe source.

**Backends (`src/nimui/backend`)** pair a *platform* (window/events/frame loop) with a *renderer*; chosen at compile time
with `-d:nimuiPlatform=sdl|dom -d:nimuiRenderer=pixie|dom` (defaults follow the target). See [BACKENDS.md](BACKENDS.md).

- **sdl + pixie (native):** each dirty frame the tree is flattened into draw ops (styles, images, text) and rasterised
  on the CPU with Pixie, then uploaded through SDL3. Text is cached per label; clip scopes use pooled layers.
- **dom + dom (browser):** every component owns a few absolutely positioned DOM elements. A per-frame sync walks the
  tree and compares a cheap *fingerprint* of everything the elements depend on; only changed components touch the
  DOM (the sync is incremental). **If you add an input that affects the drawn output you must add it to the fingerprint**
  (`ownLayerSame`/`collectNums` in `renderer/dom/component_impl.nim`), and anything that can *disappear* must be removed from the DOM.

**Performance design** (details in `docs/dev/HANDOFF_PROMPT.md`): `Style` objects are shared and cached per
(type, id, classes) chain — never mutate a shared style, `clone()` first; CSS directives are parsed lazily; `Variant`
is a `ref`; per-component tables are lazy. On the JS target value objects/strings are copied on assignment, so hot
paths avoid copies; `tools/explorer/patch_js_hash.js` replaces the slow string hash after compilation.

**Tests** compare against expectations and the Haxe behaviour: headless tests render to images, live tests drive a real
SDL window under Xvfb with injected events, and a browser suite drives the DOM backend in headless Chromium.
