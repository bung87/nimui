## Reports active compiler and platform backend identifiers.

proc backendId*(): string =
  when defined(js):
    "html5"
  else:
    "sdl-pixie"
