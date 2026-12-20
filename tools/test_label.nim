import pixie
import ../src/nimui/toolkit
import ../src/nimui/core/component
import ../src/nimui/core/screen
import ../src/nimui/components/label
import ../src/nimui/styles/composite_style_sheet
import ../src/nimui/styles/style
import ../src/nimui/validation/invalidation_flags
import ../src/nimui/backend/toolkit_init
import ../src/nimui/backend/component_impl

applyCurrentTheme()
let img = newImage(300, 100)
img.fill(rgba(255, 255, 255, 255))

let l = newLabel("Hello, nimui!")
l.left = 20; l.top = 20
discard screen.instance().addComponent(l)
l.syncComponentValidation()
echo "label size: ", l.width(), " x ", l.height(), " text: ", l.textDisplay.textWidthVal, "x", l.textDisplay.textHeightVal
renderTo(l, img)
img.writeFile("/tmp/label.png")
echo "ok"
echo "ready: ", l.isReady, " td nil: ", l.textDisplay.isNil, " text: '", (if l.textDisplay.isNil: "" else: l.textDisplay.textVal), "'"
echo "font: ", (if l.textDisplay.isNil: "-" else: l.textDisplay.fontInfo.name), " implFont nil: ", (if l.textDisplay.isNil: true else: l.textDisplay.implFont.isNil)
echo "style fontName: ", l.style.fontName, " size: ", l.style.fontSize, " classes: ", l.classes
echo "flags invalid: ", l.isComponentInvalid(), " compW: ", l.compWidth, " autoW: ", l.autoWidth()
echo "componentReady: ", l.componentReady, " initialized: ", l.isInitialized, " layout nil: ", l.layout.isNil
let s2 = toolkit.styleSheet().buildStyleFor(l)
echo "fresh style fontName: ", s2.fontName
l.invalidateComponent()
echo "after invalidate: ", l.isAllInvalid, " ", l.invalidationFlags
l.validateComponent(false)
echo "after validate: style font: ", l.style.fontName, " equal: ", l.style.equalTo(s2)
let sz = l.layout.calcAutoSize()
echo "calcAutoSize: ", sz.width, " x ", sz.height, " layout.component nil: ", l.layout.component.isNil
