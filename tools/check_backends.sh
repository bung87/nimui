#!/bin/bash
# Verifies the platform x renderer matrix: valid pairs compile, invalid pairs fail with a clear message.
cd "$(dirname "$0")/.."
FAIL=0
try() { # name, expect(ok|fail), grep-pattern-for-fail, nim args...
  local name=$1 expect=$2 pat=$3; shift 3
  out=$(nim "$@" --noNimblePath --hints:off --warnings:off --threads:on -o:/tmp/backend_probe tools/backend_probe.nim 2>&1); rc=$?
  if [ "$expect" = ok ]; then
    if [ $rc -eq 0 ]; then echo "PASS  $name compiles"; else echo "FAIL  $name should compile"; echo "$out" | grep Error | head -2; FAIL=1; fi
  else
    if [ $rc -ne 0 ] && echo "$out" | grep -q "$pat"; then echo "PASS  $name rejected ($pat)"; else echo "FAIL  $name should be rejected with '$pat'"; echo "$out" | grep Error | head -2; FAIL=1; fi
  fi
}
try "sdl + pixie (native default)" ok "" c
try "sdl + dom"   fail "needs a raster renderer\|needs the js target" c -d:nimuiRenderer=dom
try "dom platform + pixie renderer" fail "platform dom needs nimuiRenderer=dom" c -d:nimuiPlatform=dom
try "unknown renderer" fail "unknown nimuiRenderer" c -d:nimuiRenderer=nope
try "dom + dom (js default)" ok "" js
try "js + pixie renderer" fail "Error" js -d:nimuiPlatform=dom -d:nimuiRenderer=pixie
exit $FAIL
