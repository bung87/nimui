## compile-only probe used by tools/check_backends.sh: pulls in the platform and the renderer entry points
import ../src/ui/backend/app_impl
import ../src/ui/backend/screen_impl
let app = newAppImpl()
let fb = newFrameBuffer(1, 1)
echo "probe ok ", rasterOutput
