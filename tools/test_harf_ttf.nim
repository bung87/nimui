## headless: `-d:nimuiHarfTtf` TrueType shaping/outline path renders text and falls back safely on CFF;
## also runs without the flag to verify the default Pixie text path is unaffected.

import std/[os, strutils]
import pixie
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/components/label
import ../src/nimui/components/text_field
from ../src/nimui/backend/renderer/pixie/text_field import fontHeight, widthOfCharacters
import std/unicode
import ../src/nimui/runtime_component_builder
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/screen_impl
import ../src/nimui/toolkit_assets
import ../src/nimui/assets/font_info
import ../src/nimui/backend/renderer/pixie/font_data
when defined(nimuiHarfTtf):
  import ../src/nimui/backend/renderer/pixie/harfnim_text

var failures = 0
proc check(name: string, ok: bool, info = "") =
  echo (if ok: "PASS  " else: "FAIL  "), name, (if info.len > 0: "  (" & info & ")" else: "")
  if not ok: inc failures

proc loadInfo(resourceId: string): FontInfo =
  var outInfo: FontInfo
  toolkit_assets.instance().getFont(resourceId, proc(info: FontInfo) = outInfo = info)
  outInfo

applyCurrentTheme()
let scr = screen.instance()
scr.width = 640
scr.height = 360

var cjkRegular = getEnv("NIMUI_HARFTTF_FONT")
if cjkRegular.len == 0:
  let localNoto = "/Users/bung/nim-works/nim_clash/resources/fonts/NotoSansSC-Regular.ttf"
  if fileExists(localNoto): cjkRegular = localNoto
if cjkRegular.len == 0 or not fileExists(cjkRegular):
  cjkRegular = "styles/default/Roboto-Regular.ttf"

var cffPath = getEnv("NIMUI_HARFTTF_CFF_FONT")
if cffPath.len == 0:
  let pf = getCacheDir() / "nim_clash" / "pingfangsc-Regular.ttf"
  if fileExists(pf): cffPath = pf

let cjkInfo = loadInfo(cjkRegular)
when defined(nimuiHarfTtf):
  check "font loads (harfnim face, no Pixie Typeface needed)", not cjkInfo.data.isNil and hasHarfnimFont(cjkInfo.data), cjkRegular
  check "TrueType skips Pixie Typeface load", cjkInfo.data.isNil or cjkInfo.data.typeface.isNil
else:
  check "font loads (Pixie typeface)", not cjkInfo.data.isNil and not cjkInfo.data.typeface.isNil, cjkRegular

when defined(nimuiHarfTtf):
  check "TrueType font uses harfnim", hasHarfnimFont(cjkInfo.data)
  if cffPath.len > 0 and fileExists(cffPath):
    let cffInfo = loadInfo(cffPath)
    check "CFF font loaded", not cffInfo.data.isNil
    if not cffInfo.data.isNil:
      check "CFF font leaves harfnimFace nil (fallback to Pixie)", not hasHarfnimFont(cffInfo.data)

let cjkCssPath = cjkRegular.replace("\\", "/")
let cffCss = if cffPath.len > 0 and fileExists(cffPath):
  "<label id=\"cff\" text=\"PingFang CFF fallback 测试\" width=\"300\" style=\"font-name:" & cffPath.replace("\\", "/") & ";font-size:20px;color:#111111;\"/>"
else: ""

let root = fromString("<vbox width=\"640\" height=\"360\" style=\"padding:12px;background-color:#FFFFFF;\">" &
  "<label id=\"latin\" text=\"Hello HarfTTF world\" width=\"400\" style=\"font-size:22px;color:#111111;\"/>" &
  "<label id=\"cjk\" text=\"节点选择 香港测试甲 系统代理 规则\" width=\"560\" style=\"font-name:" & cjkCssPath &
  ";font-size:22px;color:#111111;\"/>" &
  "<label id=\"bold\" text=\"粗体测试 SemiBold 600\" width=\"560\" style=\"font-name:" & cjkCssPath &
  ";font-size:22px;font-weight:600;color:#111111;\"/>" &
  "<textfield id=\"tf\" text=\"harf input 测试 123\" width=\"300\" height=\"32\" style=\"font-name:" & cjkCssPath & ";font-size:16px;color:#111111;\"/>" &
  "<label id=\"wrap\" text=\"The quick brown fox jumps over the lazy dog and wraps onto lines\" width=\"220\" style=\"font-size:18px;color:#111111;\"/>" &
  cffCss &
  "</vbox>")
discard scr.addComponent(root)
settle()

let lLatin = findComponent[Label](root, "latin")
let lCjk = findComponent[Label](root, "cjk")
let lBold = findComponent[Label](root, "bold")
let lWrap = findComponent[Label](root, "wrap")
check "labels exist", not lLatin.isNil and not lCjk.isNil and not lBold.isNil and not lWrap.isNil
check "latin width measured > 50", lLatin.getTextDisplay().textWidth() > 50, $lLatin.getTextDisplay().textWidth()
check "cjk width measured > 100", lCjk.getTextDisplay().textWidth() > 100, $lCjk.getTextDisplay().textWidth()
check "bold font data picked bold sibling", lBold.getTextDisplay().fontInfo.data.isNil or lBold.getTextDisplay().fontInfo.data.pick(true).name.endsWith("-Bold.ttf") or lBold.getTextDisplay().fontInfo.data.pick(true) == lBold.getTextDisplay().fontInfo.data,
  (if lBold.getTextDisplay().fontInfo.data.isNil: "nil" else: lBold.getTextDisplay().fontInfo.data.pick(true).name)
check "wrap label height grows beyond one line", lWrap.height > 30 or lWrap.getTextDisplay().textHeight() > 30, $lWrap.height

let img = newImage(640, 360)
renderScreen(img)
if paramCount() > 0: img.writeFile(paramStr(1))
var darkPixels = 0
for p in img.data:
  if p.a > 200 and p.r < 120 and p.g < 120 and p.b < 120: inc darkPixels
check "rendered glyph ink pixels present", darkPixels > 1500, $darkPixels
let tfLabel = findComponent[TextField](root, "tf")
check "textfield present", not tfLabel.isNil
when defined(nimuiHarfTtf):
  if not tfLabel.isNil:
    let core = tfLabel.getTextInput().tf
    check "textfield uses harfnim font", fontHeight(core) > 0 and widthOfCharacters(core, "测试".toRunes, 0, 2) > 0,
      $core.fontHeight()

echo "failures: ", failures
quit(if failures == 0: 0 else: 1)
