#!/bin/bash
# Shows every explorer view in the native app and records a screenshot + stderr per view.
# usage: scan_app.sh <explorer binary> <outdir> [first] [last]
BIN=${1:-/tmp/explorer}; OUT=${2:-/tmp/exscan}; FIRST=${3:-0}; LAST=${4:-84}
mkdir -p $OUT; export LD_LIBRARY_PATH=${SDL_LIB:-/home/claude/work/sdl3/sdl3-3.4.16-linux-x64/lib} DISPLAY=:99 SDL_VIDEODRIVER=x11
pgrep Xvfb >/dev/null || { rm -f /tmp/.X99-lock; setsid nohup Xvfb :99 -screen 0 1280x800x24 >/tmp/xvfb.log 2>&1 & sleep 2; }
for i in $(seq $FIRST $LAST); do
  EXPLORER_VIEW=$i EXPLORER_SHOT=$OUT/v$i.png timeout 25 $BIN > $OUT/v$i.log 2>&1; echo $? > $OUT/v$i.rc
  grep -v "xkbcomp\|Warning:\|^>" $OUT/v$i.log > $OUT/v$i.err
done
echo "done $FIRST..$LAST"
