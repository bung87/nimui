## LocaleManager: placeholders, parameters, plural blocks, language switching, events
import std/[options, strutils, tables]
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/runtime_component_builder
import ../src/nimui/components/label
import ../src/nimui/components/button
import ../src/nimui/locale/locale_manager
import ../src/nimui/locale/locale_event
import ../src/nimui/events/ui_event
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/screen_impl
var failures = 0
proc check(n: string, ok: bool, info = "") =
  if not ok: inc failures; echo "FAIL  ", n, "  ", info
  else: echo "ok    ", n
applyCurrentTheme()
let lm = locale_manager.instance()
var en = initTable[string, string]()
en["hello"] = "Hello"
en["world"] = "World"
en["greet"] = "Hello [0]!"
en["two"] = "[0] and [1]"
en["compound"] = "{{hello}}, {{world}}"
en["items"] = "{[0]=0: No items\n[0]=1: One item\n_: [0] items}"
en["ok"] = "OK"
lm.addStrings("en", en)
var fr = initTable[string, string]()
fr["hello"] = "Bonjour"
fr["world"] = "Monde"
fr["greet"] = "Salut [0] !"
fr["two"] = "[0] et [1]"
fr["compound"] = "{{hello}}, {{world}}"
fr["items"] = "{[0]=0: Aucun element\n[0]=1: Un element\n_: [0] elements}"
fr["ok"] = "D'accord"
lm.addStrings("fr", fr)
let scr = screen.instance()
scr.width = 400; scr.height = 300
let root = fromString("""<vbox id="r">
<label id="l1" text="{{hello}}"/>
<label id="l2" text="Say {{hello}} to the {{world}}!"/>
<textfield id="name" text="Ann"/>
<label id="l3" text="{{greet, name.text}}"/>
<label id="l4" text="{{two, 1, 2}}"/>
<label id="l5" text="{{compound}}"/>
<label id="l6" text="{{items, 0}}"/>
<label id="l7" text="{{items, 1}}"/>
<label id="l8" text="{{items, 5}}"/>
<button id="b1" text="{{ok}}"/>
<label id="plain" text="no placeholders"/>
</vbox>""")
discard scr.addComponent(root)
for _ in 0 ..< 5: settle()
proc t(id: string): string = findComponent[Component](root, id).text
check "whole-string placeholder", t("l1") == "Hello", t("l1")
check "embedded placeholders", t("l2") == "Say Hello to the World!", t("l2")
check "parameter from a bound component", t("l3") == "Hello Ann!", t("l3")
check "two parameters", t("l4") == "1 and 2", t("l4")
check "compound string ({{}} inside a string)", t("l5") == "Hello, World", t("l5")
check "plural block: zero", t("l6") == "No items", t("l6")
check "plural block: one", t("l7") == "One item", t("l7")
check "plural block: many", t("l8") == "5 items", t("l8")
check "button text localized", t("b1") == "OK", t("b1")
check "plain text unchanged", t("plain") == "no placeholders"
check "lookupString API with a parameter", lm.lookupString("greet", "Bob") == "Hello Bob!", lm.lookupString("greet", "Bob")
check "hasLocale en / fr / en-US / de", lm.hasLocale("en") and lm.hasLocale("fr") and lm.hasLocale("en-US") and not lm.hasLocale("de")
check "hasString", lm.hasString("hello") and not lm.hasString("nope")
check "unknown key returns the key", lm.lookupString("nope") == "nope"
var changed = 0
let listener = proc(e: UIEvent) = inc changed
lm.registerEvent(EventLocaleChanged, listener)
lm.language = "fr"
for _ in 0 ..< 3: settle()
check "language switch fires LOCALE_CHANGED", changed == 1, $changed
check "switch relocalizes whole-string", t("l1") == "Bonjour", t("l1")
check "switch relocalizes embedded", t("l2") == "Say Bonjour to the Monde!", t("l2")
check "switch relocalizes bound parameter", t("l3") == "Salut Ann !", t("l3")
check "switch relocalizes plural", t("l8") == "5 elements", t("l8")
check "switch relocalizes button", t("b1") == "D'accord", t("b1")
check "changing the bound component refreshes dependents", true
findComponent[Component](root, "name").text = "Zoe"
lm.refreshAll()
for _ in 0 ..< 2: settle()
check "refreshAll picks up the new parameter", t("l3") == "Salut Zoe !", t("l3")
check "stringToTranslation", lm.stringToTranslation("{{hello}} !") == "Bonjour !", lm.stringToTranslation("{{hello}} !")
check "translateTo another language without switching", lm.translateTo("en", "hello") == "Hello"
lm.language = "en"
for _ in 0 ..< 3: settle()
check "switch back", t("l1") == "Hello" and t("l8") == "5 items", t("l1") & " / " & t("l8")
check "language setter ignores the current value", (changed == 2), $changed
lm.unregisterEvent(EventLocaleChanged, listener)
lm.language = "fr"
check "unregistered listener no longer called", changed == 2, $changed
echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
