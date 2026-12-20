## Connects the script engine to components: inline `onclick="..."` handlers, `<script>` blocks,
## `${...}` bindings, dynamic property access, and the built-in global functions / classes that
## HaxeUI scripts commonly use. Importing this module (done by backend/toolkit_init) switches it on.
import std/[tables, strutils, options, math, random]
import ../util/variant
import ../util/log
import ../core/component
import ../core/dynamic_hooks
import ../core/interactive_component
import ../events/ui_event
import ../events/event_type
import ../runtime_component_builder
import ../containers/form
import ../containers/dialogs/dialogs
import ../backend/message_box_base
import ../components/canvas
import ../components/slider
import ../components/atlas_player
import ../locale/locale_manager
import ./script

type
  ScriptBox = ref object
    ctx: ScriptContext
    root: Component

  ScriptFunction* = proc(args: seq[Variant]): Variant {.closure.}
  ScriptGetter* = proc(): Variant {.closure.}
  ScriptSetter* = proc(v: Variant) {.closure.}

var
  gPendingWires: seq[proc() {.closure.}]
  gStack: seq[ScriptBox]
  gFunctions: Table[string, ScriptFunction]
  gGetters: Table[string, ScriptGetter]
  gSetters: Table[string, ScriptSetter]

proc registerScriptFunction*(path: string, fn: ScriptFunction) = gFunctions[path] = fn
proc registerScriptProperty*(path: string, getter: ScriptGetter, setter: ScriptSetter = nil) =
  gGetters[path] = getter
  if not setter.isNil: gSetters[path] = setter

proc asComponent(v: Variant): Component =
  if v.kind == vkComponent: Component(v.compRef) else: nil

proc colorText(v: Variant): string =
  if v.kind == vkInt: "#" & toHex(v.intVal and 0xFFFFFF, 6) else: v.toString()

# ------------------------------------------------------------------ dynamic component access
proc getProp(c: Component, name: string, found: var bool): Variant =
  found = true
  case name
  of "value":
    if c of Slider: return toVariant(Slider(c).pos)
    return c.value
  of "pos":
    if c of Slider: return toVariant(Slider(c).pos)
  of "text": return toVariant(c.text)
  of "width": return toVariant(c.width())
  of "height": return toVariant(c.height())
  of "disabled": return toVariant(c.disabled)
  of "hidden": return toVariant(c.hidden)
  of "id": return toVariant(c.id)
  of "userData": return c.userData
  of "componentGraphics":
    if c of Canvas: return toVariant(c)
  else: discard
  if c.behaviours.isRegistered(name): return c.behaviours.get(name)
  found = false
  newVariant()

proc setProp(c: Component, name: string, v: Variant): bool =
  result = true
  case name
  of "userData": c.userData = v
  of "disabled": c.disabled = v.toBool()
  of "hidden": (if v.toBool(): c.hide() else: c.show())
  of "width": c.width = v.toFloat()
  of "height": c.height = v.toFloat()
  of "value":
    if c of Slider: Slider(c).pos = v.toFloat() else: c.value = v
  of "pos":
    if c of Slider: Slider(c).pos = v.toFloat() else: return false
  of "text": c.behaviours.set("text", v)
  else:
    if c.behaviours.isRegistered(name) and name notin ["backgroundColor"]:
      c.behaviours.set(name, v)
    else:
      applyProperty(c, name, (if name.toLowerAscii().endsWith("color"): colorText(v) else: v.toString()))

proc collect(c: Component, tail: string, acc: var seq[Variant]) =
  for ch in c.childComponents:
    if ch.className.toLowerAscii() == tail or ch.nodeName.toLowerAscii() == tail: acc.add toVariant(ch)
    collect(ch, tail, acc)

proc callMethodOn(c: Component, name: string, args: seq[Variant], found: var bool): Variant =
  found = true
  case name
  of "show": c.show()
  of "hide": c.hide()
  of "fadeIn": c.fadeIn()
  of "fadeOut": c.fadeOut()
  of "focus": (if c of InteractiveComponent: InteractiveComponent(c).focus = true else: found = false)
  of "submit":
    if c of Form: Form(c).submit() else: found = false
  of "clear":
    if c of Canvas: Canvas(c).graphics.clear() else: found = false
  of "play":
    if c of AtlasPlayer: AtlasPlayer(c).play() else: found = false
  of "stop":
    if c of AtlasPlayer: AtlasPlayer(c).stop() else: found = false
  else: found = false
  newVariant()

# ------------------------------------------------------------------ context per built view
proc newBox(): ScriptBox =
  let box = ScriptBox(ctx: newScriptContext())
  let ctx = box.ctx
  ctx.lookupName = proc(name: string, found: var bool): Variant =
    if not box.root.isNil:
      let c = findComponent[Component](box.root, name, recursive = true)
      if not c.isNil:
        found = true
        return toVariant(c)
    found = false
    newVariant()
  ctx.getMember = proc(base: Variant, name: string, found: var bool): Variant =
    let c = asComponent(base)
    if c.isNil: found = false; return newVariant()
    getProp(c, name, found)
  ctx.setMember = proc(base: Variant, name: string, value: Variant): bool =
    let c = asComponent(base)
    not c.isNil and setProp(c, name, value)
  ctx.callMethod = proc(base: Variant, name: string, args: seq[Variant], found: var bool): Variant =
    let c = asComponent(base)
    if c.isNil: found = false; return newVariant()
    callMethodOn(c, name, args, found)
  ctx.getGlobal = proc(path: string, found: var bool): Variant =
    found = gGetters.hasKey(path)
    if found: gGetters[path]() else: newVariant()
  ctx.setGlobal = proc(path: string, value: Variant): bool =
    if gSetters.hasKey(path): gSetters[path](value); true else: false
  ctx.callGlobal = proc(path: string, args: seq[Variant], found: var bool): Variant =
    found = true
    if path == "findComponents":
      var acc: seq[Variant]
      if not box.root.isNil and args.len > 0:
        let cls = args[0].toString().split('.')[^1].toLowerAscii()
        collect(box.root, cls, acc)
      return toVariantSeq(acc)
    if gFunctions.hasKey(path): return gFunctions[path](args)
    found = false
    newVariant()
  box

proc currentBox(): ScriptBox =
  if gStack.len > 0: gStack[^1] else: nil

proc eventObject(e: UIEvent): Variant =
  var o = initTable[string, Variant]()
  if not e.isNil:
    if not e.target.isNil: o["target"] = toVariant(e.target)
    o["type"] = toVariant(e.`type`)
    o["value"] = e.value
  Variant(kindVal: vkObject, objVal: o)

proc runHandler(box: ScriptBox, c: Component, e: UIEvent, code: string) =
  try:
    let env = newEnv(box.ctx)
    env.define("this", toVariant(c))
    env.define("event", eventObject(e))
    discard box.ctx.run(code, env)
  except ScriptError as ex:
    logWarn "script error in '" & code[0 ..< min(code.len, 60)] & "': " & ex.msg

proc attachHandler(c: Component, event, code: string) =
  var box = currentBox()
  if box.isNil:
    box = newBox()                        # built outside fromString (templates): resolve ids lazily from the top ancestor
  let b = box
  c.registerEvent(eventType[UIEvent](event), proc(e: UIEvent) =
    if b.root.isNil:
      var top: Component = c
      while not top.parentComponent.isNil: top = top.parentComponent
      b.root = top
    runHandler(b, c, e, code))

proc attachBinding(c: Component, prop, expr: string) =
  var box = currentBox()
  if box.isNil: box = newBox()
  let b = box
  let node = try: parseExpression(expr) except ScriptError: nil
  if node.isNil:
    logWarn "bad binding expression: " & expr
    return
  proc refresh() =
    try:
      let env = newEnv(b.ctx)
      discard setProp(c, prop, eval(node, env))
    except ScriptError as ex:
      logWarn "binding '" & expr & "': " & ex.msg
  # re-evaluate whenever a referenced component changes (identifiers at the start of member chains)
  var ids: seq[string]
  proc walk(n: Node) =
    if n.isNil: return
    if n.kind == nkIdent: ids.add n.s
    for k in n.kids: walk(k)
  walk(node)
  # the tree is complete once the view is finished: hook up then (and compute the initial value)
  var wired = false
  proc wire() =
    if wired or b.root.isNil: return
    wired = true
    for id in ids:
      let src = findComponent[Component](b.root, id, recursive = true)
      if not src.isNil: src.registerEvent(EventChange, proc(e: UIEvent) = refresh())
    refresh()
  gPendingWires.add wire

proc beginBuild() = gStack.add newBox()

proc endBuild(root: Component) =
  if gStack.len == 0: return
  let box = gStack.pop()
  box.root = root
  for w in gPendingWires: w()
  gPendingWires.setLen(0)

# ------------------------------------------------------------------ built-in globals
proc msgType(s: string): MessageBoxType =
  try: parseEnum[MessageBoxType](s.toLowerAscii()) except ValueError: MessageBoxType.Info

proc installBuiltins() =
  registerScriptFunction("trace", proc(a: seq[Variant]): Variant = (if a.len > 0: logWarn a[0].toString()); newVariant())
  registerScriptFunction("Std.string", proc(a: seq[Variant]): Variant = toVariant(a[0].toString()))
  registerScriptFunction("Std.int", proc(a: seq[Variant]): Variant = toVariant(int(a[0].toFloat())))
  registerScriptFunction("Std.parseInt", proc(a: seq[Variant]): Variant = toVariant(try: parseInt(a[0].toString()) except ValueError: 0))
  registerScriptFunction("Std.parseFloat", proc(a: seq[Variant]): Variant = toVariant(try: parseFloat(a[0].toString()) except ValueError: 0.0))
  registerScriptFunction("Math.floor", proc(a: seq[Variant]): Variant = toVariant(int(floor(a[0].toFloat()))))
  registerScriptFunction("Math.ceil", proc(a: seq[Variant]): Variant = toVariant(int(ceil(a[0].toFloat()))))
  registerScriptFunction("Math.round", proc(a: seq[Variant]): Variant = toVariant(int(round(a[0].toFloat()))))
  registerScriptFunction("Math.abs", proc(a: seq[Variant]): Variant = toVariant(abs(a[0].toFloat())))
  registerScriptFunction("Math.max", proc(a: seq[Variant]): Variant = toVariant(max(a[0].toFloat(), a[1].toFloat())))
  registerScriptFunction("Math.min", proc(a: seq[Variant]): Variant = toVariant(min(a[0].toFloat(), a[1].toFloat())))
  registerScriptFunction("Math.random", proc(a: seq[Variant]): Variant = toVariant(rand(1.0)))
  let dialogsFn = proc(a: seq[Variant]): Variant =
    discard messageBox(a[0].toString(), (if a.len > 1: a[1].toString() else: "Message"),
                       (if a.len > 2: msgType(a[2].toString()) else: MessageBoxType.Info))
    newVariant()
  for p in ["messageBox", "Dialogs.messageBox", "haxe.ui.containers.dialogs.Dialogs.messageBox"]:
    registerScriptFunction(p, dialogsFn)
  for p in ["haxe.ui.locale.LocaleManager.instance.language", "LocaleManager.instance.language"]:
    registerScriptProperty(p, proc(): Variant = toVariant(locale_manager.instance().language),
                           proc(v: Variant) = locale_manager.instance().language = v.toString())

installBuiltins()
dynamicGetHook = getProp
scriptBeginHook = beginBuild
scriptEndHook = endBuild
scriptHandlerHook = attachHandler
scriptBlockHook = proc(code: string) =
  let box = currentBox()
  if box.isNil: return
  try: discard box.ctx.run(code)
  except ScriptError as ex: logWarn "script block error: " & ex.msg
scriptBindingHook = attachBinding
