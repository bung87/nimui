import std/[strutils, tables]
import ../src/nimui/util/variant
import ../src/nimui/scripting/script
var failures = 0
proc check(ok: bool, name: string, info = "") =
  if ok: echo "ok    ", name
  else: echo "FAIL  ", name, "  ", info; inc failures
let ctx = newScriptContext()
var log: seq[string]
ctx.callGlobal = proc(path: string, args: seq[Variant], found: var bool): Variant =
  found = true
  case path
  of "log": log.add args[0].toString(); toVariant(true)
  of "util.Logger.log": log.add args[0].toString(); toVariant(true)
  of "Math.max": toVariant(max(args[0].toFloat(), args[1].toFloat()))
  of "list": toVariantSeq([toVariant(1), toVariant(2), toVariant(3)])
  else: found = false; newVariant()
proc ev(src: string): Variant = ctx.run(src)
check(ev("1 + 2 * 3").toInt() == 7, "precedence")
check(ev("(1 + 2) * 3").toInt() == 9, "parentheses")
check(ev("'a' + 'b' + 1").toString() == "ab1", "string concat")
check(ev("10 / 4").toFloat() == 2.5, "division")
check(ev("7 % 3").toInt() == 1, "modulo")
check(ev("1 < 2 && 2 < 3").toBool(), "logic")
check(ev("false || 'x'").toString() == "x", "|| returns operand")
check(ev("!false").toBool(), "not")
check(ev("true ? 'y' : 'n'").toString() == "y", "ternary")
discard ev("var a = 5; a += 3; a *= 2")
check(ev("a").toInt() == 16 or ev("a").toFloat() == 16.0, "locals persist per run?", $ev("a"))
check(ev("var x = 1; var y = 2; x = y = 9; x + y").toInt() == 18, "chained assignment")
check(ev("var s = 0; for (i in [1,2,3,4]) s += i; s").toInt() == 10, "for-in with array literal")
check(ev("var r = ''; if (1 > 2) r = 'a'; else if (2 > 1) r = 'b'; else r = 'c'; r").toString() == "b", "if / else if / else")
discard ev("function twice(v) { return v * 2; } function fib(n) { if (n < 2) return n; return fib(n - 1) + fib(n - 2); }")
check(ev("twice(21)").toInt() == 42, "function call")
check(ev("fib(10)").toInt() == 55, "recursion")
discard ev("util.Logger.log('hello ' + 2)")
check(log == @["hello 2"], "static path call", $log)
check(ev("Math.max(3, 9)").toFloat() == 9.0, "global namespace call")
check(ev("var t = 0; for (v in list()) t += v; t").toInt() == 6, "iterate host array")
check(ev("[10,20,30][1]").toInt() == 20, "array index")
check(ev("'abc'.length").toInt() == 3, "string length")
var raised = false
try: discard ev("1 +")
except ScriptError: raised = true
check(raised, "syntax error raises ScriptError")
echo "failures: ", failures
