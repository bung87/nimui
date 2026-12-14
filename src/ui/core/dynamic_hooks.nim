## Late-bound dynamic property access, installed by the scripting runtime. Lets lower layers (locale
## parameters, bindings) read `a.b.c` style property chains without depending on the script engine.
import ./component_base
import ../util/variant

var dynamicGetHook*: proc(c: Component, name: string, found: var bool): Variant {.closure.} = nil
