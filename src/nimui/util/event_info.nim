## Lookup registry mapping event names to registered event classes.

import std/tables

var nameToType*: Table[string, string] = initTable[string, string]()
