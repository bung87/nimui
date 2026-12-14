## Backend-neutral diagnostics (stderr on native targets, the browser console on js).
when defined(js):
  proc logWarn*(msg: string) =
    let m = cstring(msg)
    {.emit: "console.warn(`m`);".}
else:
  proc logWarn*(msg: string) = stderr.writeLine msg
