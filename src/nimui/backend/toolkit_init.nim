## Backend bootstrap: registers core + backend theme modules and applies the active theme.
import ../toolkit
import ../scripting/script_runtime   # inline scripts (onclick="...", <script>, ${...}) are on for every app
import ../themes/theme_manager
import ../styles/css_functions   # registers min/max/clamp/rgb/platform-color/lookup/lighten/darken
import ../core/screen as screenMod
import ../themes/module_loader
import ./embedded_assets
import ./component_graphics_impl
import ../locale/locale_manager
import ../parsers/modules/module_parser
import ../parsers/modules/module
import ../util/module_properties
import ../tooltips/tooltip_manager as tooltipMgr
import ../actions/action_manager as actionMgr
import ../actions/keyboard_action_input_source

var gThemesLoaded = false

proc loadBuiltinThemes*() =
  discard tooltipMgr.instance()      # Haxe creates ToolTipManager.instance lazily; component tooltips need it
  if gThemesLoaded: return
  gThemesLoaded = true
  actionMgr.instance().registerInputSource(newKeyboardActionInputSource())   # module.xml <actions><source KeyboardActionInputSource>
  for xmlName in ["haxeui-core/module.xml", "kha_module.xml"]:
    for p in newModuleParser().parse(readTextResource(xmlName)).properties: setModuleProperty(p.name, p.value)
  loadModuleThemes(readTextResource("haxeui-core/module.xml"))
  loadModuleThemes(readTextResource("kha_module.xml"), isBackend = true)
  loadPropertiesStrings("en", readTextResource("haxeui-core/locale/en/std-strings.properties"))
  locale_manager.instance().language = "en"

proc applyCurrentTheme*() =
  loadBuiltinThemes()
  theme_manager.instance().applyTheme(toolkit.theme())

proc reapplyTheme*() =
  ## re-applies the current theme and restyles every component (e.g. after the UI scale changed)
  theme_manager.instance().applyTheme(toolkit.theme())
  screenMod.instance().invalidateAll()

proc changeTheme*(name: string) =
  ## Haxe `Toolkit.theme = name` once the toolkit is initialised: re-applies the theme and restyles every component
  if toolkit.theme() == name: return
  toolkit.`theme=`(name)
  theme_manager.instance().applyTheme(name)
  screenMod.instance().invalidateAll()
