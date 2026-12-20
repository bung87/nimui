#!/bin/bash
# usage: native_shot.sh <binary> <out.png> [seconds]   runs a native nimui app under Xvfb and captures the screen
BIN=$1; OUT=$2; SECS=${3:-5}
pgrep Xvfb >/dev/null || { rm -f /tmp/.X99-lock; setsid nohup Xvfb :99 -screen 0 1280x800x24 >/tmp/xvfb.log 2>&1 & sleep 2; }
export DISPLAY=:99 SDL_VIDEODRIVER=x11 LD_LIBRARY_PATH=${SDL_LIB:-/home/claude/work/sdl3/sdl3-3.4.16-linux-x64/lib}
$BIN >/tmp/native_shot.log 2>&1 &
PID=$!
sleep $SECS
import -display :99 -window root "$OUT" 2>/dev/null
kill $PID 2>/dev/null; wait $PID 2>/dev/null
grep -v "xkbcomp\|Warning:\|^>" /tmp/native_shot.log | head -8
