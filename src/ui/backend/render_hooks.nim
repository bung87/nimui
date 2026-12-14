## Hooks a renderer can fire towards the platform/app without depending on it.
var onFontLoaded*: proc() {.closure.} = nil   ## a late-loading font arrived: re-measure text and repaint
