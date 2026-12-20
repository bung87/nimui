## Key-value configuration properties management.

import std/[tables, strutils]

type
  Properties* = ref object
    props: Table[string, string]

proc newProperties*(): Properties =
  Properties(props: initTable[string, string]())

proc setProp*(p: Properties, name: string, value: string) =
  let trimmedName = name.strip()
  if trimmedName.len == 0:
    return
  p.props[trimmedName] = value.strip()

proc fromString*(p: Properties, content: string) =
  p.props.clear()
  for rawLine in content.splitLines():
    let line = rawLine.strip()
    if line.len != 0 and not line.startsWith("#"):
      let eqIdx = line.find('=')
      if eqIdx != -1:
        p.setProp(line[0 ..< eqIdx], line[eqIdx + 1 .. ^1])

proc fromFile*(p: Properties, filePath: string) =
  p.fromString(readFile(filePath))

proc exists*(p: Properties, name: string): bool {.inline.} =
  p.props.hasKey(name)

proc getProp*(p: Properties, name: string, defaultValue: string = ""): string =
  p.props.getOrDefault(name, defaultValue)

proc getPropInt*(p: Properties, name: string, defaultValue: int = 0): int =
  let strVal = p.getProp(name)
  if strVal.len == 0:
    return defaultValue
  try:
    parseInt(strVal)
  except ValueError:
    defaultValue

proc getPropBool*(p: Properties, name: string, defaultValue: bool = false): bool =
  let strVal = p.getProp(name)
  if strVal.len == 0:
    return defaultValue
  case strVal.toLowerAscii()
  of "true", "1", "yes": true
  of "false", "0", "no": false
  else: defaultValue

iterator names*(p: Properties): string =
  for k in p.props.keys():
    yield k

proc addAll*(this: Properties, other: Properties) =
  if other.isNil:
    return
  for k, v in other.props:
    this.setProp(k, v)

proc len*(p: Properties): int {.inline.} =
  p.props.len

proc `[]`*(p: Properties, name: string): string {.inline.} =
  p.getProp(name)

proc `[]=`*(p: Properties, name: string, value: string) {.inline.} =
  p.setProp(name, value)
