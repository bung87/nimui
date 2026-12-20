## SVGs with width/height attributes render at that size, not at the viewBox size
import ../src/nimui/toolkit_assets
import ../src/nimui/assets/image_info
var failures = 0
proc check(name: string, ok: bool) =
  if ok: echo "PASS  ", name
  else:
    echo "FAIL  ", name
    inc failures
proc sizeOf(svg: string): (int, int) =
  var r = (-1, -1)
  instance().imageFromBytes(svg, proc(info: ImageInfo) = r = (info.width, info.height))
  r
const body = "<path fill=\"white\" d=\"M0 0h100v100H0z\"/></svg>"
check "width/height beat viewBox", sizeOf("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"24\" height=\"24\" viewBox=\"0 0 512 512\">" & body) == (24, 24)
check "viewBox only", sizeOf("<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 48 32\">" & body) == (48, 32)
check "same size", sizeOf("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"16\" height=\"16\" viewBox=\"0 0 16 16\">" & body) == (16, 16)
echo "failures: ", failures
