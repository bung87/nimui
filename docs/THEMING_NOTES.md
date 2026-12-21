# Theme notes: two default-look recipes

These are HaxeUI's default styles (kept as they are so apps look like their HaxeUI counterparts). If they look wrong for
your app, override them in your own CSS; the snippets below have **not** been run through the explorer's visual checks.

## Full-bleed tab pages (workspace tabs)
`default/tabs.css` gives `.tabview > .tabview-content` a border and `padding: 8px`, so pages with `width="100%" height="100%"`
are inset and framed. For workspace-style tabs remove them on that tabview (`no-padding no-border` style names), or in CSS:

```css
.workspace-tabs > .tabview-content { padding: 0; border: none; }
```
```xml
<tabview styleName="workspace-tabs" width="100%" height="100%">
  <box text="Page" width="100%" height="100%"/>
</tabview>
```

## Splitter grippers: a consistent rest / hover / down look
`default/splitters.css` gives the gripper no background at rest and a grey bar on `:hover` / `:down`, so on a white area the
control seems to change identity. Either give the rest state the same base, or keep all states transparent and style only the
grip indicator:

```css
/* always a bar */
.horizontal-splitter-gripper, .vertical-splitter-gripper { background-color: $solid-background-color; }
/* or never a bar (hover/down only change the cursor) */
.horizontal-splitter-gripper:hover, .vertical-splitter-gripper:hover,
.horizontal-splitter-gripper:down,  .vertical-splitter-gripper:down  { background-color: none; }
```
(The gripper `:hover` state itself is now driven by pointer tracking and cleared when the pointer leaves, including after a drag.)
