# Styled text spans (syntax highlighting)

`TextField` and `TextArea` can colour runs of their text: native (SDL + Pixie) and in the browser (DOM).

```nim
import nimui/components/[text_area, text_styling]
import nimui/util/syntax_highlight

area.text = source
area.setStyleSpans(highlight(source, "nim", lightTheme))           # "nim", "xml"/"html", "css", "json"
area.registerEvent(EventChange, proc(e: UIEvent) =                  # re-highlight while editing
  area.setStyleSpans(highlight(area.text, "nim", lightTheme)))
area.clearStyleSpans()
```
* A `TextSpan` is `(start, len, color, background, bold)`, positions are **characters (runes)**, 0-based, sorted and
  non-overlapping; colours are `0xRRGGBB` (`-1` = unchanged). Build your own list for search hits, errors, ...
* `highlight` is a small lexer (not a parser): fine for viewers and simple editors, linear time. `lightTheme` / `darkTheme`
  are presets; pass your own `SyntaxTheme` to change the colours.
* Spans are positions: after the text changes recompute them (until then the old positions apply).
* Selection colours win over span colours. Use a monospace font (`font-name: monospace`) for code.

How it renders
* Native: the text field draws each line run by run (`TextField.spans`, `drawStyled`); backgrounds are filled behind the run.
  `bold` needs a bold face: natively that exists for fonts with a `...-Bold.ttf` sibling (Roboto does; the system monospace
  fallback has none) and glyph advances stay those of the regular face, so bold is only exact for monospace fonts.
* Browser: the native `<textarea>` keeps editing (caret, selection, IME) with transparent text; a `<div>` behind it with the
  same font, box, wrapping and scroll position paints the coloured runs.

Limits: the browser layer exists for multiline text areas only (single-line fields get spans natively, which has not been tested); no italic;
very long documents re-render the whole coloured layer on every change (fine up to a few thousand lines).
