#!/bin/bash
# usage: runlive.sh <binary> [args]  -- starts Xvfb if needed and runs a live SDL test
pgrep Xvfb >/dev/null || { rm -f /tmp/.X99-lock; setsid nohup Xvfb :99 -screen 0 800x600x24 >/tmp/xvfb.log 2>&1 & sleep 2; }
LD_LIBRARY_PATH="${SDL_LIB:+$SDL_LIB:}${LD_LIBRARY_PATH:-}" DISPLAY=:99 SDL_VIDEODRIVER=x11 timeout 150 "$@" 2>&1 | grep -v "xkbcomp\|Warning:\|^>"
