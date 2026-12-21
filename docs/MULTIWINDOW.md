# Multiple windows (native / SDL3)

```nim
let app = newAppImpl()
app.init(proc() = ...main UI...)

# from anywhere (event handlers, timers, ...):
let w = app.openWindow("Settings", 420, 300, proc(w: NativeWindow) =
  # runs with the new window active: screen.instance() is *its* screen
  discard screen.instance().addComponent(fromString(xml)))
w.onCloseRequest = proc(): bool = true       # return false to keep it open
w.close()                                    # close it from code
app.withWindow(w, proc() = label.text = "x") # run code in that window's context
discard w.addComponent(someComponent)        # add a root component to it
```
How it works: every window has its own SDL window, renderer, frame buffer **and its own Screen, FocusManager, ToolTipManager,
in-app WindowManager, DragManager and NavigationManager**. The platform swaps these singletons in when an SDL event or a frame
belongs to a window, so toolkit code (`screen.instance()`, focus, popups, tooltips, in-app `Window`s/dialogs) always acts on the
window that is being served. Window events are routed by window id; damage tracking (dirty rectangles) is per window.

* Timers, `callLater`, validation and file-dialog results run in the **main window's** context; use `app.withWindow(w, ...)`
  inside them to touch another window's UI.
* Keyboard focus is per window; hover ends when the pointer leaves a window.
* Closing the main window ends the app; secondary windows are disposed (their components too) when closed.
* The UI scale (HiDPI) and theme are application-wide and follow the main window.
* Not supported: moving a component between windows, dragging between windows, per-window themes/scale, a browser equivalent
  (the DOM backend is one page).
* Events injected without a window id (as the live tests do) go to the active window.
